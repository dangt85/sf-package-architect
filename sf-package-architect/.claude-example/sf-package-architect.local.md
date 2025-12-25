---
packages:
  - name: "MyPackage"
    namespace: "mypkg"
    apiVersion: "62.0"
  - name: "AnotherPackage"
    namespace: "anotherpkg"
    apiVersion: "61.0"
---

# SF Package Architect Settings

This file configures the Salesforce Package Architect plugin for your project.

## Configuration

Copy this file to `.claude/sf-package-architect.local.md` in your project root and customize for your packages.

### Required Fields

- `name`: Human-readable package name
- `namespace`: Package namespace prefix (lowercase, no special characters)
- `apiVersion`: Target Salesforce API version (e.g., "62.0")

### Multiple Packages

You can configure multiple packages in a single project by adding entries to the `packages` array.
