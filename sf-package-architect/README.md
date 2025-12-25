# Salesforce Package Architect

A comprehensive Claude Code plugin for designing and implementing production-ready Salesforce managed packages following the Well Architected Framework and enterprise best practices.

## Overview

**sf-package-architect** guides Claude Code to build high-quality Salesforce managed packages (2GP) with:

- **Architecture**: All 5 Well Architected Framework pillars (Trusted, Easy, Adaptable, Composable, Connected)
- **Code Quality**: DRY, SOLID principles with framework-agnostic enterprise patterns
- **Security**: CRUD/FLS enforcement, sharing rules, input validation
- **Testing**: TDD approach with comprehensive coverage and quality checks
- **Lifecycle**: Complete workflow from design through release, including CumulusCI integration

## Features

### Skills (Auto-Activated)

Claude automatically applies these skills based on context:

- **salesforce-well-architected**: Design guidance for all 5 Well Architected pillars
- **managed-package-architecture**: 2GP structure, namespaces, versioning, ISV/LMA considerations
- **apex-enterprise-patterns**: Service/Domain/Selector patterns, security, governor limits
- **lwc-enterprise-patterns**: Component architecture, state management, Jest testing
- **package-development-lifecycle**: Step-by-step workflows, CI/CD with CumulusCI, beta releases

### Commands (User-Invoked)

- `/design-package` - Interactive wizard to design package architecture
- `/scaffold-package` - Generate package structure with base utility classes
- `/validate-architecture` - Check package against Well Architected Framework
- `/generate-apex` - Create Apex classes/triggers with patterns and tests
- `/generate-lwc` - Create LWC components with accessibility and tests

### Agents (Autonomous)

- **architecture-validator**: Validates designs against all 5 Well Architected pillars
- **enterprise-pattern-enforcer**: Reviews code for DRY, SOLID, security violations
- **test-coverage-optimizer**: Analyzes coverage and generates quality tests

### Hooks (Event-Driven)

- **PreToolUse**: Validates Apex files before writing (naming, security, patterns)
- **PostToolUse**: Suggests test file creation after writing code

## Installation

### From Marketplace
```bash
claude plugin install sf-package-architect
```

### Local Development
```bash
cd /home/dangt/projects/sf-isv-claude
claude --plugin-dir sf-package-architect
```

### Project-Specific
Copy plugin to your project:
```bash
cp -r sf-package-architect /path/to/your-project/.claude-plugin/
```

## Configuration

Create `.claude/sf-package-architect.local.md` in your project:

```markdown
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

Configuration for your Salesforce managed package development.
```

### Required Settings

- `namespace`: Package namespace prefix
- `apiVersion`: Target Salesforce API version

### Multiple Package Support

You can configure multiple packages in a single project by adding multiple entries to the `packages` array.

## Quick Start

### 1. Design Your Package
```
/design-package
```
Follow the interactive wizard to define your package architecture.

### 2. Scaffold Structure
```
/scaffold-package
```
Generates SFDX project structure with base utility classes.

### 3. Generate Components
```
/generate-apex
/generate-lwc
```
Create Apex classes or LWC components with enterprise patterns and tests.

### 4. Validate Architecture
```
/validate-architecture
```
Check your package against Well Architected Framework.

## Usage Examples

### Creating a Service Class
```
/generate-apex
> Type: class
> Pattern: Service
> Name: AccountService
```
Generates `AccountService.cls` and `AccountServiceTest.cls` with enterprise patterns.

### Creating an LWC Component
```
/generate-lwc
> Type: container
> Name: accountDashboard
```
Generates component with accessibility features and Jest test.

### Validating Design
After designing your package, Claude automatically invokes the architecture-validator agent to check against all 5 Well Architected pillars.

## Well Architected Framework Coverage

### Trusted
- Security patterns (CRUD/FLS/sharing)
- Input validation
- Secure coding practices

### Easy
- User experience patterns
- Error handling
- Lightning Web Components best practices

### Adaptable
- Extensible architecture
- Configuration over customization
- Upgrade-safe patterns

### Composable
- Modular design
- Reusable components
- Service layer patterns

### Connected
- Integration patterns
- API design
- Event-driven architecture

## Development Workflow

1. **Design**: Use `/design-package` to plan architecture
2. **Scaffold**: Use `/scaffold-package` to create structure
3. **Develop**: Use `/generate-apex` and `/generate-lwc` for components
4. **Test**: TDD approach with auto-generated test classes
5. **Validate**: Use `/validate-architecture` to ensure compliance
6. **Package**: Follow package-development-lifecycle skill guidance
7. **Release**: CumulusCI integration for deployment

## Prerequisites

- Salesforce DX CLI (`sf`)
- Git
- Node.js (for LWC development)
- CumulusCI (optional, for CI/CD)

## Contributing

Contributions welcome! This plugin is designed to be standalone and framework-agnostic.

## License

MIT

## Support

For issues, feature requests, or questions, please file an issue in the plugin repository.

## Version History

### 0.1.0 (Initial Release)
- 5 specialized skills for Salesforce package development
- 5 commands for package lifecycle
- 3 autonomous agents for validation and optimization
- 2 event-driven hooks for real-time validation
- Multi-package configuration support
