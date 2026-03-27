---
name: web-testing
description: >
  Best practices for testing and validating web applications. Teaches agents how
  to review HTML/CSS/JS for correctness, accessibility, and responsiveness using
  file inspection and shell commands (curl, grep, node).
---

# Web Testing Skill

Evaluate web application code for quality, accessibility, and correctness. Use file reading and shell commands to validate — no browser automation required.

## Validation Approach

Test in this order:

1. **Structure** — HTML validity and semantics
2. **Style** — CSS quality and responsiveness
3. **Behavior** — JavaScript correctness
4. **Accessibility** — WCAG 2.1 AA compliance

## HTML Validation

Check for:

- [ ] `<!DOCTYPE html>` declaration present
- [ ] `<html lang="en">` (or appropriate language)
- [ ] `<meta charset="UTF-8">` in `<head>`
- [ ] `<meta name="viewport" content="width=device-width, initial-scale=1.0">`
- [ ] Semantic elements used: `<header>`, `<main>`, `<nav>`, `<section>`, `<footer>`
- [ ] No `<div>` soup — divs only for layout, not for semantic meaning
- [ ] All `<img>` tags have `alt` attributes
- [ ] All `<form>` inputs have associated `<label>` elements
- [ ] No duplicate `id` attributes

Shell check example:
```bash
# Count semantic elements vs divs
grep -c '<main\|<header\|<nav\|<section\|<footer' index.html
grep -c '<div' index.html
```

## CSS Validation

Check for:

- [ ] No inline styles in HTML (all styles in CSS files or `<style>` blocks)
- [ ] CSS custom properties used for colors/spacing (theming support)
- [ ] Media queries present for responsive breakpoints
- [ ] No `!important` overuse (max 2-3 in entire stylesheet)
- [ ] Font sizes use `rem` or `em`, not `px`

Shell check example:
```bash
# Check for responsive design
grep -c '@media' styles.css
# Check for inline styles
grep -c 'style=' index.html
```

## JavaScript Validation

Check for:

- [ ] No global variables (use `const`/`let` inside functions or modules)
- [ ] Event listeners use delegation where appropriate
- [ ] No `var` declarations (use `const` or `let`)
- [ ] Error handling present for user interactions
- [ ] No `console.log` left in production code (use sparingly)
- [ ] DOM queries cached (not repeated in loops)

Shell check example:
```bash
# Check for var usage
grep -n '\bvar\b' app.js
# Check for console.log
grep -n 'console.log' app.js
```

## Accessibility Checklist (WCAG 2.1 AA)

- [ ] Color contrast ratio >= 4.5:1 for normal text, >= 3:1 for large text
- [ ] All interactive elements reachable via keyboard (Tab/Shift+Tab)
- [ ] Visible focus indicators on interactive elements (`:focus` styles)
- [ ] `aria-label` or `aria-labelledby` on custom interactive components
- [ ] `aria-live="polite"` regions for dynamic content updates
- [ ] Skip-to-content link for keyboard users
- [ ] No information conveyed by color alone

## Scoring Guide

When evaluating, score each dimension 1-10:

| Score | Meaning |
|-------|---------|
| 9-10 | Excellent — meets all criteria, no issues |
| 7-8 | Good — minor issues that don't affect functionality |
| 5-6 | Acceptable — some issues that should be fixed |
| 3-4 | Poor — significant issues affecting usability |
| 1-2 | Failing — critical issues, does not meet basic requirements |

Focus feedback on the lowest-scoring dimensions. Provide specific file names, line references, and fix suggestions.
