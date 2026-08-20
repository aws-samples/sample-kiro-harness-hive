import json
import os
import subprocess
import tempfile
import unittest
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
AGENTS = ROOT / "agents"


def load_agent(name: str) -> dict:
    return json.loads((AGENTS / f"{name}.json").read_text())


class SpritesIntegrationTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.agents = {
            role: load_agent(f"sprites-webapp-{role}")
            for role in ("orchestrator", "lifecycle", "planner", "worker", "evaluator")
        }

    def test_agent_configs_have_supported_fields(self):
        supported = {
            "name",
            "description",
            "prompt",
            "mcpServers",
            "tools",
            "toolAliases",
            "allowedTools",
            "excludedTools",
            "resources",
            "hooks",
            "includeMcpJson",
            "includePowers",
            "model",
            "keyboardShortcut",
            "welcomeMessage",
            "permissions",
            "toolsSettings",
        }
        for role, agent in self.agents.items():
            with self.subTest(role=role):
                self.assertEqual(agent["name"], f"sprites-webapp-{role}")
                self.assertTrue(agent["description"])
                self.assertTrue(agent["prompt"])
                self.assertEqual(set(agent) - supported, set())
                self.assertLessEqual(set(agent.get("allowedTools", [])), set(agent["tools"]))
                self.assertNotIn("*", agent["tools"])

    def test_referenced_skills_exist(self):
        prefix = "skill://.kiro/skills/"
        setup = (ROOT / "setup.sh").read_text()
        for role, agent in self.agents.items():
            for resource in agent.get("resources", []):
                with self.subTest(role=role, resource=resource):
                    self.assertTrue(resource.startswith(prefix))
                    relative = resource.removeprefix(prefix)
                    local_file = ROOT / "skills" / relative
                    installed_name = Path(relative).parts[0]
                    self.assertTrue(
                        local_file.is_file() or f"--skill {installed_name}" in setup,
                        f"{resource} is neither bundled nor installed by setup.sh",
                    )

    def test_orchestrator_delegates_without_sprites_access(self):
        orchestrator = self.agents["orchestrator"]
        self.assertEqual(orchestrator["mcpServers"], {})
        self.assertFalse(any(tool.startswith("@sprites") for tool in orchestrator["tools"]))
        trusted = orchestrator["toolsSettings"]["subagent"]["trustedAgents"]
        self.assertEqual(
            set(trusted),
            {
                "sprites-webapp-lifecycle",
                "sprites-webapp-planner",
                "sprites-webapp-worker",
                "sprites-webapp-evaluator",
            },
        )

    def test_planner_has_no_sprites_access(self):
        planner = self.agents["planner"]
        self.assertNotIn("mcpServers", planner)
        self.assertFalse(any(tool.startswith("@sprites") for tool in planner["tools"]))

    def test_remote_agents_share_one_mcp_configuration(self):
        configs = []
        for role in ("lifecycle", "worker", "evaluator"):
            server = self.agents[role]["mcpServers"]["sprites"]
            configs.append(server)
            self.assertEqual(server["url"], "https://sprites.dev/mcp")
            self.assertEqual(server["type"], "http")
            self.assertEqual(
                server["oauth"]["oauthScopes"],
                ["sprites:read", "sprites:write"],
            )
            self.assertNotIn("headers", server)
            self.assertEqual(server["autoApprove"], [])
        self.assertEqual(configs[0], configs[1])
        self.assertEqual(configs[1], configs[2])

    def test_lifecycle_is_the_only_agent_that_can_destroy(self):
        destroy = "@sprites/destroy_sprite"
        for role, agent in self.agents.items():
            with self.subTest(role=role):
                if role == "lifecycle":
                    self.assertIn(destroy, agent["tools"])
                    self.assertNotIn(destroy, agent["allowedTools"])
                else:
                    self.assertNotIn(destroy, agent["tools"])
        self.assertNotIn("@sprites/checkpoint_restore", self.agents["lifecycle"]["tools"])
        self.assertNotIn("@sprites/exec", self.agents["lifecycle"]["tools"])

    def test_worker_has_build_and_launch_capabilities(self):
        worker = self.agents["worker"]
        tools = set(worker["tools"])
        required = {
            "@sprites/file_read",
            "@sprites/file_write",
            "@sprites/file_list",
            "@sprites/exec",
            "@sprites/service_create",
            "@sprites/service_start",
            "@sprites/service_get",
            "@sprites/service_logs",
            "@sprites/checkpoint_create",
        }
        self.assertLessEqual(required, tools)
        self.assertNotIn("@sprites/create_sprite", tools)
        self.assertNotIn("@sprites/destroy_sprite", tools)
        self.assertIn("Never emulate a missing filesystem tool", worker["prompt"])

    def test_evaluator_cannot_mutate_lifecycle_or_application_files(self):
        tools = set(self.agents["evaluator"]["tools"])
        self.assertIn("@sprites/exec", tools)
        self.assertIn("@sprites/file_read", tools)
        self.assertIn("@sprites/service_get", tools)
        forbidden = {
            "@sprites/create_sprite",
            "@sprites/destroy_sprite",
            "@sprites/file_write",
            "@sprites/service_create",
            "@sprites/service_start",
            "@sprites/checkpoint_create",
            "@sprites/checkpoint_restore",
        }
        self.assertEqual(tools & forbidden, set())

    def test_setup_installs_skill_and_workdir(self):
        setup = (ROOT / "setup.sh").read_text()
        self.assertIn(".kiro/skills/sprites-harness", setup)
        self.assertIn("skills/sprites-harness/SKILL.md", setup)
        self.assertIn("webapp-sprites/{tasks,evolution}", setup)
        self.assertEqual(setup.count("--agent kiro-cli"), 3)

    def test_setup_installs_sprites_agents_and_skill(self):
        with tempfile.TemporaryDirectory() as temp:
            temp_path = Path(temp)
            bin_path = temp_path / "bin"
            bin_path.mkdir()
            for command in ("kiro-cli", "node", "npm"):
                stub = bin_path / command
                stub.write_text("#!/bin/sh\nexit 0\n")
                stub.chmod(0o755)

            npx = bin_path / "npx"
            npx.write_text(
                "#!/bin/sh\n"
                "case \" $* \" in\n"
                "  *' --agent kiro-cli '*) ;;\n"
                "  *) echo 'missing explicit Kiro target' >&2; exit 1 ;;\n"
                "esac\n"
                "skill=''\n"
                "while [ \"$#\" -gt 0 ]; do\n"
                "  if [ \"$1\" = '--skill' ]; then shift; skill=$1; break; fi\n"
                "  shift\n"
                "done\n"
                "mkdir -p \".kiro/skills/$skill\"\n"
                "printf '%s\\n' \"# $skill\" > \".kiro/skills/$skill/SKILL.md\"\n"
            )
            npx.chmod(0o755)

            env = os.environ.copy()
            env["PATH"] = f"{bin_path}:{env['PATH']}"
            subprocess.run(
                ["bash", str(ROOT / "setup.sh")],
                cwd=temp_path,
                env=env,
                check=True,
                capture_output=True,
                text=True,
            )

            self.assertTrue((temp_path / ".kiro/skills/sprites-harness/SKILL.md").is_file())
            for skill in ("pptx", "webapp-testing", "web-design-guidelines"):
                self.assertTrue((temp_path / f".kiro/skills/{skill}/SKILL.md").is_file())
            for role in self.agents:
                self.assertTrue(
                    (temp_path / f".kiro/agents/sprites-webapp-{role}.json").is_file()
                )
            self.assertTrue((temp_path / "webapp-sprites/tasks").is_dir())
            self.assertTrue((temp_path / "webapp-sprites/evolution/lessons.md").is_file())

            lessons = temp_path / "webapp/evolution/lessons.md"
            lessons.write_text("# Preserved lesson\n")
            subprocess.run(
                ["bash", str(ROOT / "setup.sh")],
                cwd=temp_path,
                env=env,
                check=True,
                capture_output=True,
                text=True,
            )
            self.assertEqual(lessons.read_text(), "# Preserved lesson\n")

    def test_example_documents_remote_authority_and_cleanup(self):
        example = (ROOT / "examples/sprites-web-app-dev.md").read_text()
        self.assertIn("authoritative", example)
        self.assertIn("remote-manifest.md", example)
        self.assertIn("explicitly name the task and confirm destruction", example)

    def test_kiro_in_sprite_scripts_are_syntactically_valid(self):
        scripts = [
            ROOT / "scripts/kiro-in-sprite.sh",
            ROOT / "scripts/bootstrap-kiro-in-sprite.sh",
        ]
        for script in scripts:
            with self.subTest(script=script.name):
                self.assertTrue(script.stat().st_mode & 0o111)
                subprocess.run(["bash", "-n", str(script)], check=True)

    def test_kiro_in_sprite_cli_validates_target_before_provisioning(self):
        script = ROOT / "scripts/kiro-in-sprite.sh"
        help_result = subprocess.run(
            [str(script), "--help"], capture_output=True, text=True, check=True
        )
        self.assertIn("--sprite NAME", help_result.stdout)

        missing = subprocess.run([str(script)], capture_output=True, text=True)
        self.assertEqual(missing.returncode, 2)
        self.assertIn("--sprite is required", missing.stderr)

        invalid = subprocess.run(
            [str(script), "--sprite", "NOT SAFE"], capture_output=True, text=True
        )
        self.assertEqual(invalid.returncode, 2)
        self.assertIn("Sprite name must", invalid.stderr)

    def test_kiro_in_sprite_cli_provisions_with_exact_name(self):
        script = ROOT / "scripts/kiro-in-sprite.sh"
        with tempfile.TemporaryDirectory() as temp:
            temp_path = Path(temp)
            bin_path = temp_path / "bin"
            bin_path.mkdir()
            log_path = temp_path / "sprite-calls.log"
            sprite_stub = bin_path / "sprite"
            sprite_stub.write_text(
                "#!/bin/sh\n"
                "printf '%s\\n' \"$*\" >> \"$SPRITE_STUB_LOG\"\n"
                "case \" $* \" in\n"
                "  *' api '*) printf '%s\\n' '{\"sprites\":[]}' ;;\n"
                "esac\n"
                "exit 0\n"
            )
            sprite_stub.chmod(0o755)

            env = os.environ.copy()
            env.pop("SPRITE_TOKEN", None)
            env["PATH"] = f"{bin_path}:{env['PATH']}"
            env["SPRITE_STUB_LOG"] = str(log_path)
            result = subprocess.run(
                [str(script), "--sprite", "kiro-harness-test", "--no-launch"],
                env=env,
                capture_output=True,
                text=True,
            )
            self.assertEqual(result.returncode, 0, result.stdout + result.stderr)

            calls = log_path.read_text()
            self.assertIn("/v1/sprites?prefix=kiro-harness-test", calls)
            self.assertIn("create kiro-harness-test", calls)
            self.assertIn("file push --sprite kiro-harness-test", calls)
            self.assertIn("exec --sprite kiro-harness-test", calls)
            self.assertIn("Kiro Harness Hive is ready", result.stdout)

    def test_kiro_bootstrap_uses_official_installer_without_piping_to_shell(self):
        bootstrap = (ROOT / "scripts/bootstrap-kiro-in-sprite.sh").read_text()
        self.assertIn("https://cli.kiro.dev/install", bootstrap)
        self.assertIn('bash "$KIRO_DOWNLOAD_DIR/install.sh"', bootstrap)
        self.assertNotIn("curl -fsSL https://cli.kiro.dev/install | bash", bootstrap)
        self.assertIn("if kiro-cli whoami", bootstrap)
        self.assertIn("authenticated agent validation is deferred", bootstrap)
        self.assertIn('kiro-cli agent validate --path "$config"', bootstrap)

    def test_readme_documents_both_sprites_integrations(self):
        readme = (ROOT / "README.md").read_text()
        self.assertIn("Build and launch harness workloads on Sprites", readme)
        self.assertIn("Run Kiro itself inside a Sprite", readme)
        self.assertTrue((ROOT / "examples/kiro-in-a-sprite.md").is_file())


if __name__ == "__main__":
    unittest.main()
