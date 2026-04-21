# Contributing

Thanks for wanting to improve this curriculum.

## Ways to help

1. **Corrections** — AWS changes things. If something's wrong or outdated, PR a fix.
2. **Better analogies** — if you found a module confusing and figured out a clearer way to explain it, share it.
3. **New scaling patterns** — real ones you've run in production, with the tradeoffs.
4. **War stories** — postmortems you can share (redacted) for the Pitfalls doc.
5. **Labs that work** — tested end-to-end, with teardown.

## PR checklist

- [ ] The text is in the same voice as the rest of the curriculum (direct, opinionated, tradeoffs explicit)
- [ ] Any CLI commands actually run in a clean account
- [ ] Any Terraform applies cleanly
- [ ] Costs are estimated where relevant
- [ ] Teardown steps included for any lab
- [ ] No AWS account IDs, real ARNs, or secrets in examples

## Style

- Headings are questions or statements, not keywords
- Code blocks have a real purpose (runnable, not illustrative pseudocode)
- "Always/never" claims require justification
- Opinions are labeled as opinions

## What not to add

- Vendor FUD (bashing other orchestrators)
- Certification exam questions (this isn't a cert-prep repo)
- "Complete" reference material that duplicates AWS docs — link out instead

## Local dev

```bash
git clone <repo>
cd ecs-mastery
# Docs only — no build step for Markdown
```

If you add the MkDocs site layer, include `pip install -r requirements.txt && mkdocs serve`.
