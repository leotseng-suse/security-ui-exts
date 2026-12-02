# feat(demo): limit registry names to 63 characters in the create form

## Description

The scanner copies the registry name into a Kubernetes label value, which allows at most 63 characters.
A longer name used to fail only after Create. The create form now shows an error as soon as the name is
too long, and Create stays disabled.

## Test

1. Open Vulnerability Scanner > Advanced > Registries configuration and click Create.
2. Paste a 64-character name: the error appears and Create is disabled.

## E2E test request

- **Page(s):** Registries configuration create form (RegistriesPage)
- **What changed:** Names of up to 63 characters are accepted; a longer name shows an error under the Name field and Create is disabled.
- **Scenarios:**
  - Given the create form is open with its default Type and URI, when I type a name of exactly 63 characters, then no name error is shown and Create is enabled. Don't click it.
  - When I add one more character (64 in total), then "Name must be 63 characters or fewer" is shown under the Name field and Create is disabled.
  - When I delete that character again, then the error is gone and Create is enabled again.
- **Exact UI text / l10n keys:** `imageScanner.registries.configuration.cru.registry.name.tooLong` ("Name must be {max} characters or fewer", max = 63)
- **Tag:** @ui
- **Test data needed:** none, must pass on an empty table
- **Out of scope:** saving the registry
