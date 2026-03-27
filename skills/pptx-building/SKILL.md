---
name: pptx-building
description: >
  Best practices for generating presentation slide decks. Teaches agents how to
  structure, write, and format slides as markdown that can be converted to .pptx
  using python-pptx or similar tools.
---

# PPTX Building Skill

Generate presentation slide decks as structured markdown. Each slide is a section that can be rendered to .pptx programmatically.

## Output Format

Write slides as markdown with this structure:

```markdown
---
# Slide 1: Title Slide
**Title**: [Presentation Title]
**Subtitle**: [Context or date]
---

---
# Slide 2: [Slide Title]
- Bullet point (short phrase, not a sentence)
- Another point
- Maximum 6 bullets per slide

**Speaker Notes**: [Optional notes for the presenter]
---
```

Each slide is delimited by `---` markers. This format is parseable by python-pptx wrapper scripts.

## Slide Structure Rules

1. **Title slide**: Always first. Contains title, subtitle, and date placeholder.
2. **Agenda/Overview slide**: Second slide. Lists the topics covered.
3. **Content slides**: One key message per slide. Use the framework below.
4. **Summary slide**: Second-to-last. Top 3 takeaways.
5. **Next Steps slide**: Always last. Specific, actionable items with owners/dates.

## Content Framework: What / So What / Now What

Use this for analytical or data-driven slides:

- **What**: The fact or observation (1 line)
- **So What**: Why it matters (1-2 lines)
- **Now What**: Recommended action (1 line)

Example:
```
# Slide 5: Customer Retention
- **What**: Retention dropped from 92% to 87% in Q4
- **So What**: Churn acceleration costs ~$2M ARR if trend continues
- **Now What**: Launch win-back campaign targeting top 50 churned accounts by Feb 15
```

## Formatting Rules

- **Headings**: H1 (`#`) for slide title only
- **Body**: Bullet points, not paragraphs. Short phrases preferred.
- **Word limit**: Maximum 50 words per slide body (excluding speaker notes)
- **Data**: Use markdown tables for comparisons. Cite sources.
- **Emphasis**: Bold for key terms. No italics in slide body.
- **Numbers**: Use specific numbers, not vague language ("grew 23%" not "grew significantly")

## Quality Checklist

Before finalizing, verify:

- [ ] Every slide has exactly one clear takeaway
- [ ] No slide exceeds 50 words in the body
- [ ] Logical flow from slide to slide (each builds on the previous)
- [ ] Title slide, agenda, summary, and next-steps slides are present
- [ ] All data claims have a source noted in speaker notes
- [ ] Consistent tone and terminology throughout
- [ ] Next-steps slide has specific actions, owners, and dates
- [ ] No jargon without definition on first use
