## Description

<!-- Please provide the link to the GitHub issue you are addressing -->

Fix #XXX

<!-- Please provide the link to the documentation related to your change, if applicable -->
<!-- [Documentation](https://<insert your url>) -->

## Test

<!-- Please provides a short description about how to test your pullrequest -->

To test this pull request, you can run the following commands:

<!--
```shell
cp <to_package_directory>
go test
```
-->

## E2E test request

<!--
Optional. Fill this in and add the `ai-e2e` label to have Claude write Playwright tests for this
change. The tests arrive as a separate PR for QA review. Delete this section if the PR has no UI change.
The tests follow tests/e2e/CLAUDE.md. Describe only what a user can see in the UI.
-->

- **Page(s):** <!-- e.g. Registries configuration list (RegistriesPage) -->
- **What changed:** <!-- one or two sentences, from the user's point of view -->
- **Scenarios:** <!-- one per line, Given / When / Then -->
  - Given …, then …
  - When …, then …
- **Exact UI text / l10n keys:** <!-- keys from pkg/vulnerability-scanner/l10n/en-us.yaml -->
- **Tag:** <!-- @ui (read-only) | @functional (changes cluster state) | @needs-data (needs a scanned registry) -->
- **Test data needed:** <!-- none | the seeded registry e2e-seed and its scan | ... -->
- **Out of scope:** <!-- what not to test -->

## Additional Information

### Tradeoff

<!-- Please describe, if any, the tradeoffs that you found acceptable in this pull request -->

### Potential improvement

<!-- Please describe, if any, potential improvement that you are envisioning -->
