# feat(demo): add a Clear filters button to the registries list

## Description

Adds a **Clear filters** button at the end of the filter row on the Registries configuration list.
It is disabled while every filter is at its default, and one click resets all four filters.

## Test

1. Open Vulnerability Scanner > Advanced > Registries configuration.
2. Type in the Registry filter, click Clear filters, and check the filter is empty again.

## E2E test request

- **Page(s):** Registries configuration list (RegistriesPage)
- **What changed:** New "Clear filters" button at the end of the filter row (Registry, URI, Repositories, Status).
- **Scenarios:**
  - Given the Registries page has loaded, then a "Clear filters" button is shown and it is disabled.
  - When I type into the Registry filter, then the button becomes enabled.
  - When I click Clear filters, then the Registry, URI and Repositories filters are empty, Status shows "Any", and the button is disabled again.
  - When I change only the Status filter to "Failed", then the button becomes enabled.
- **Exact UI text / l10n keys:** `imageScanner.registries.registrytable.filters.clear` ("Clear filters"); Status default `imageScanner.general.any` ("Any")
- **Tag:** @ui
- **Test data needed:** none, must pass on an empty table
- **Out of scope:** whether the table rows get filtered
