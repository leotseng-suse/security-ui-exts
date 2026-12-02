# feat(demo): validate the VEX hub URI in the create form

## Description

The VEX hub create form had no client-side validation, so a typo in the URI was only caught by the
server. The URI field now checks the address as you type, and Create stays disabled until the form is valid.

## Test

1. Open Vulnerability Scanner > Advanced > VEX Management and click Create.
2. Type `http://example.com/vex` as the URI: an error appears under the field.
3. Change it to `https://example.com/vex` and type a name: the error is gone and Create is enabled.

## E2E test request

- **Page(s):** VEX Management create form (VexManagementPage)
- **What changed:** The VEX hub URI field shows an error for anything that isn't an https URL, and Create is disabled until Name and a valid URI are filled.
- **Scenarios:**
  - Given the create form is open and empty, then Create is disabled and no URI error is shown.
  - When I type `http://example.com/vex` into the VEX hub URI field, then "Enter a URI that starts with https://" is shown under the field and Create is disabled.
  - When I change the URI to `https://example.com/vex` and leave Name empty, then the error is gone and Create is still disabled.
  - When I then type a Name, then Create becomes enabled. Don't click it.
- **Exact UI text / l10n keys:** `imageScanner.vexManagement.cru.uri.invalid` ("Enter a URI that starts with https://"); field label `imageScanner.vexManagement.cru.uri.label` ("VEX hub URI")
- **Tag:** @ui
- **Test data needed:** none, must pass on an empty table
- **Out of scope:** saving the hub; what the server does with the URI
