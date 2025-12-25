---
name: design-package
description: Interactive wizard to design Salesforce managed package architecture following Well Architected Framework
argument-hint: ""
allowed-tools:
  - Read
  - Glob
  - Grep
  - Write
  - AskUserQuestion
---

# Instructions FOR Claude

When this command is invoked, guide the user through an interactive package design process to create a comprehensive design document.

## Overview

This command orchestrates a step-by-step design wizard that gathers requirements and generates a markdown design document for a Salesforce managed package. The design document serves as a blueprint for implementation and captures all architectural decisions.

## Execution Flow

### Step 1: Analyze Existing Code (if applicable)

Before gathering requirements, check if an SFDX project already exists:

1. Use `Glob` to search for `sfdx-project.json` in the current directory
   ```
   Glob pattern: "**/sfdx-project.json"
   ```

2. If found, use `Read` to analyze the existing project structure:
   - Check the `sfdx-project.json` for namespace, package directories, and API version
   - Use `Glob` to identify existing metadata:
     - `**/classes/*.cls` - Apex classes
     - `**/triggers/*.trigger` - Apex triggers
     - `**/objects/**/*.object-meta.xml` - Custom objects
     - `**/lwc/**/*.js` - LWC components
     - `**/flows/**/*.flow-meta.xml` - Flows
     - `**/tests/**/*Test.cls` - Test classes

3. Store analysis findings for later reference during requirements gathering

### Step 2: Gather Core Information

Use `AskUserQuestion` to collect package fundamentals sequentially:

#### 2.1 Package Basics
```
Q1: "What is the name of your Salesforce managed package?"
   Expected: String (e.g., "Account Management Suite", "Billing Engine")
   Store as: package_name

Q2: "What namespace prefix would you like? (3-15 chars, lowercase, no special chars)"
   Expected: String (e.g., "accmgt", "billing")
   Validation: Verify lowercase and alphanumeric only
   Store as: namespace

Q3: "What is your target Salesforce API version? (e.g., 62.0, 63.0)"
   Expected: Version number
   Default: "62.0"
   Store as: api_version

Q4: "Is this a new package or existing package?"
   Expected: "new" or "existing"
   Default: "new"
   Store as: package_type
```

#### 2.2 Business Context
```
Q5: "What is the primary business purpose/use case of your package?"
   Expected: String (500 chars)
   Example: "Manages account hierarchies with custom org structures and reporting"
   Store as: business_purpose

Q6: "Who are the primary users of this package? (e.g., sales reps, admins, executives)"
   Expected: String
   Store as: primary_users

Q7: "List the 3-5 key features/capabilities your package will provide"
   Expected: Comma-separated list or numbered list
   Store as: key_features (as array)
```

#### 2.3 Architecture Scope
```
Q8: "What are the main Salesforce objects your package will interact with? (e.g., Account, Opportunity, Contact)"
   Expected: Comma-separated list
   Store as: core_objects

Q9: "Will your package integrate with external systems or APIs?"
   Expected: "yes" or "no"
   If yes, ask: "Please describe the integrations (e.g., REST API to CRM, webhook handling)"
   Store as: has_integrations, integration_details

Q10: "Do you plan to create custom objects specific to this package?"
   Expected: "yes" or "no"
   If yes, ask: "List the custom objects (comma-separated, e.g., Contract__c, Service__c)"
   Store as: has_custom_objects, custom_objects

Q11: "Will this package include Lightning Web Components (LWC) for the UI?"
   Expected: "yes" or "no"
   If yes, ask: "Describe the main UI components (e.g., account dashboard, config panel)"
   Store as: has_lwc, lwc_components
```

#### 2.4 Well Architected Framework Priorities

Ask user to prioritize the 5 pillars:

```
Q12: "Which Well Architected pillar is your TOP priority? (select one)"
   Options:
     - Trusted (security, compliance, reliability)
     - Easy (UX, accessibility, performance)
     - Adaptable (extensibility, configuration, scale)
     - Composable (modularity, reusability)
     - Connected (integration, APIs, events)
   Store as: pillar_priority_1

Q13: "Which is your SECOND priority?"
   Options: (same as above, excluding Q12 selection)
   Store as: pillar_priority_2

Q14: "Any other pillars of concern? (comma-separated or 'none')"
   Store as: other_pillar_concerns
```

#### 2.5 Technical Requirements
```
Q15: "What is the expected scale? (e.g., for 10 users, 100 users, enterprise scale)"
   Expected: String
   Store as: scale_expectations

Q16: "Do you need complex declarative features (flows, process builder)?"
   Expected: "yes" or "no"
   If yes, ask: "Describe the main flows/automation needed"
   Store as: has_declarative, declarative_features

Q17: "Are there specific compliance or security requirements? (e.g., HIPAA, SOC 2)"
   Expected: String or "none"
   Store as: compliance_requirements

Q18: "Do you plan to support package upgrades and versioning?"
   Expected: "yes" or "no"
   Default: "yes"
   Store as: versioning_strategy
```

#### 2.6 Team and Release Information
```
Q19: "Will other developers work on this package?"
   Expected: "yes" or "no"
   If yes, ask: "How many developers? (approximate)"
   Store as: is_team_project, num_developers

Q20: "When do you plan to release the first version?"
   Expected: String (e.g., "Q1 2025", "3 months", "ASAP")
   Store as: release_timeline
```

### Step 3: Use Existing Code Analysis (if available)

If Step 1 found an existing `sfdx-project.json`:

1. Reference the existing code analysis in the design document
2. Ask clarifying questions about existing components:
   ```
   Q: "I found existing components in your project:
       - {count} Apex classes
       - {count} LWC components
       - {count} Custom objects

       Should the design document cover existing or new components?"
   Options: "existing", "new", "both"
   ```

### Step 4: Generate Design Document

Create a comprehensive markdown design document with the following structure:

```markdown
# [Package Name] - Managed Package Design Document

**Document Date:** [Today's date]
**Package Namespace:** `[namespace]`
**Target API Version:** [api_version]
**Status:** Design Phase

---

## 1. Executive Summary

### Business Purpose
[business_purpose]

### Primary Users
[primary_users]

### Key Features
[key_features formatted as bulleted list]

---

## 2. Package Overview

### Package Identity
- **Name:** [package_name]
- **Namespace:** [namespace]
- **Type:** Second-Generation Managed Package (2GP)
- **API Version:** [api_version]
- **Scale:** [scale_expectations]
- **Release Timeline:** [release_timeline]

### Package Scope
[Description of what the package includes/excludes]

---

## 3. Well Architected Framework Alignment

### Pillar Priorities
1. **Primary:** [pillar_priority_1]
2. **Secondary:** [pillar_priority_2]
3. **Other Concerns:** [other_pillar_concerns]

### Trusted (Security & Reliability)

**Compliance Requirements:**
[compliance_requirements or "No specific compliance requirements"]

**Security Architecture:**
- All Apex classes will declare appropriate sharing mode (`with sharing` for multi-tenant security)
- CRUD/FLS checks on all database operations
- Input validation for all user-supplied data
- Encrypted storage for sensitive fields
- Secure API authentication and authorization

**Reliability Patterns:**
- Comprehensive error handling with user-friendly messages
- Graceful degradation when external dependencies fail
- Robust exception logging without exposing sensitive data
- >90% test coverage requirement

**Considerations:**
[Generated based on package features]

### Easy (User Experience & Performance)

**User Experience Strategy:**
- Lightning Design System (SLDS) compliance for all UI components
- Mobile-responsive design for field force use
- Intuitive navigation and workflow design
- Accessibility (WCAG 2.1 AA) compliance
- Contextual help and tooltips

**Performance Targets:**
- Page load time: <3 seconds
- API response time: <1 second
- SOQL query optimization to prevent N+1 patterns
- Efficient bulk operations

**Key Interactions:**
[lwc_components or "N/A - No UI components"]

### Adaptable (Extensibility & Scale)

**Configuration Strategy:**
- Custom Metadata Types for configuration without customization
- Custom Settings for user preferences
- Platform Events for scalable integrations
- Exposed global classes/interfaces for extensions

**Scalability Considerations:**
- Bulkified Apex code for large data volumes
- Governor limit aware architecture
- Asynchronous processing for long-running operations
- Efficient SOQL queries with selective filters

**Upgrade Compatibility:**
- Backward compatibility across version upgrades
- Deprecation warnings for changing APIs
- Safe custom field handling
- Clear migration paths for breaking changes

### Composable (Modularity & Reusability)

**Module Structure:**
[Based on package type and features]

**Reusable Components:**
- Service classes for business logic
- Selector classes for SOQL queries
- Utility classes for common functions
- Shared LWC components

**Layered Architecture:**
```
Presentation Layer (LWC, Flows)
  ↓
Service Layer (Business Logic)
  ↓
Selector Layer (Data Access)
  ↓
Database (Salesforce Objects)
```

### Connected (Integration & APIs)

**Integration Points:**
[has_integrations and integration_details or "N/A - No external integrations"]

**API Design:**
- Global Apex interfaces/classes for subscriber customization
- Invocable actions for Flow integration
- Platform Events for event-driven architecture
- REST APIs for external integrations

**Data Exchange Patterns:**
[Based on integrations]

---

## 4. Architecture Overview

### Core Objects & Data Model

**Standard Objects:**
[core_objects formatted as bulleted list]

**Custom Objects:**
[custom_objects formatted as bulleted list or "None planned at this time"]

**Key Relationships:**
[Brief description of object relationships]

### Component Structure

**Apex Components:**
- Service classes - Business logic and workflows
- Selector classes - Data access and SOQL queries
- Trigger handlers - Event-driven logic
- Utility classes - Shared functionality
- Test classes - Comprehensive test coverage

**LWC Components:**
[lwc_components formatted as list or "No LWC components planned"]

**Declarative Components:**
[declarative_features formatted as list or "No flows/automation planned"]

---

## 5. Development Approach

### Methodology
- **Test-Driven Development (TDD):** Write tests before code
- **Enterprise Patterns:** Service/Selector/Domain layer architecture
- **Code Quality:** DRY principle, SOLID design, consistent naming conventions
- **Review Process:** Code review before merge to main branch

### Testing Strategy
- Unit tests for all Apex classes (minimum 90% coverage)
- Integration tests for complex workflows
- LWC tests using Jest framework
- Security tests for CRUD/FLS compliance

### Team Structure
[is_team_project and num_developers info or "Solo development"]

---

## 6. Package Directory Structure

```
[namespace]-package/
├── force-app/                       # Main package directory
│   └── main/
│       └── default/
│           ├── classes/             # Apex classes
│           ├── triggers/            # Apex triggers
│           ├── objects/             # Custom objects & standard field extensions
│           ├── lwc/                 # Lightning Web Components
│           ├── flows/               # Automation flows
│           ├── customMetadata/      # Configuration metadata
│           ├── customSettings/      # User preferences
│           ├── staticresources/     # Static assets
│           └── tests/               # Test classes (optional separate folder)
├── sfdx-project.json               # Project configuration
├── .gitignore                       # Git configuration
├── README.md                        # Package documentation
└── SETUP_GUIDE.md                  # Setup instructions for subscribers
```

### Package Directory Configuration

**sfdx-project.json:**
```json
{
  "namespace": "[namespace]",
  "sourceApiVersion": "[api_version]",
  "packageDirectories": [
    {
      "path": "force-app",
      "package": "[package_name]",
      "versionName": "v1.0.0",
      "versionNumber": "1.0.0.NEXT"
    }
  ]
}
```

---

## 7. Security & Compliance

### Data Protection
- All sensitive data encrypted at rest
- Secure API communication (OAuth 2.0)
- Field-level security enforced via FLS checks
- Sharing model enforced via `with sharing` keyword

### Compliance
[compliance_requirements or "No specific compliance requirements identified"]

### Audit & Logging
- Critical operations logged for audit trail
- Platform Events for audit log publishing
- No sensitive data in logs or error messages

---

## 8. Integration Points

### External Integrations
[has_integrations and integration_details or "No external integrations planned"]

### Salesforce Platform Integration
- Standard objects leverage
- Custom metadata for configuration
- Platform Events for async processing
- Lightning Web Components for UI

---

## 9. Success Criteria & Metrics

### Functional Success
- All key features implemented and tested
- >90% test coverage achieved
- Zero critical security issues
- Meets API version compatibility

### Performance Metrics
- Page load time: <3 seconds
- API response: <1 second
- Bulk operations handle 10k+ records
- No governor limit violations

### User Experience
- <5 clicks to complete main workflows
- 100% keyboard accessible UI
- WCAG 2.1 AA compliance
- Mobile responsive design

### Quality Metrics
- Code review approval on all PRs
- Static code analysis warnings: 0
- Test execution time: <5 minutes
- SOQL query optimization completed

---

## 10. Next Steps

### Phase 1: Foundation (Weeks 1-2)
- [ ] Scaffold SFDX project structure
- [ ] Configure package in Dev Hub
- [ ] Create base Apex classes (Service, Selector pattern)
- [ ] Set up Git repository and CI/CD

### Phase 2: Core Development (Weeks 3-6)
- [ ] Implement core business logic
- [ ] Build Apex trigger handlers
- [ ] Create LWC components (if applicable)
- [ ] Write comprehensive tests

### Phase 3: Integration & Testing (Weeks 7-8)
- [ ] Implement external integrations
- [ ] Security review and CRUD/FLS validation
- [ ] Performance optimization
- [ ] Package creation and beta testing

### Phase 4: Release & Documentation (Weeks 9+)
- [ ] Create subscriber setup guide
- [ ] Document API interfaces
- [ ] Release beta version
- [ ] Gather feedback and iterate

---

## 11. Appendix

### Well Architected Framework References
- Trusted Pillar: Security patterns, CRUD/FLS checks, compliance
- Easy Pillar: UX design, accessibility, performance optimization
- Adaptable Pillar: Configuration, extensibility, versioning
- Composable Pillar: Service layer, reusable components, modularity
- Connected Pillar: Integration patterns, APIs, events

### Useful Resources
- [Salesforce Well Architected Framework](https://developer.salesforce.com/well-architected)
- [Second-Generation Managed Packages Documentation](https://developer.salesforce.com/docs/atlas.en-us.sfdx_dev.meta/sfdx_dev/sfdx_dev_managed2gp.htm)
- [Apex Enterprise Patterns](https://github.com/apex-enterprise-patterns)
- [Lightning Web Components Best Practices](https://developer.salesforce.com/docs/component-library/overview/components)

---

**Document Status:** Design Phase - Ready for Implementation Planning

```

### Step 5: Save Design Document

1. Use `Write` to save the design document:
   - Default filename: `[namespace]-package-design.md`
   - Default location: current working directory
   - Ask user if they want custom filename/location:
     ```
     Q: "Where would you like to save the design document?"
     Default: "[namespace]-package-design.md"
     ```

2. Confirm file creation to user with full path

### Step 6: Post-Generation Summary

After creating the design document:

1. Display summary of captured information:
   ```
   Package Design Summary:
   - Name: [package_name]
   - Namespace: [namespace]
   - Key Features: [list]
   - Well Architected Priorities: [list]
   - File Location: [path/to/file]
   ```

2. Provide next steps:
   - Review the design document
   - Share with stakeholders for feedback
   - Use `/scaffold-package` to create the project structure
   - Use `/generate-apex` to start coding

## Error Handling

1. **Existing Project Detection:**
   - If sfdx-project.json found, ask if user wants to review existing or start new design
   - Offer to integrate existing metadata into design document

2. **Invalid Input Handling:**
   - Validate namespace format (alphanumeric, lowercase, 3-15 chars)
   - Validate API version format (e.g., "62.0")
   - Prompt for correction if invalid input provided

3. **File Write Errors:**
   - Check write permissions before saving
   - Suggest alternate save location if needed
   - Display error message and offer to retry

## Usage Examples

### Example 1: Start Fresh Design Wizard
```
User: /design-package

Claude: Welcome to the Salesforce Package Architect design wizard!

I'll guide you through creating a comprehensive design document for your managed package.

Let's start with some basic questions...

Q1: What is the name of your Salesforce managed package?
> [User enters: "Account Management Suite"]
```

### Example 2: Analyze Existing Project
```
User: /design-package

Claude: I found an existing SFDX project with:
- Namespace: accmgt
- 5 Apex classes
- 2 LWC components
- 2 custom objects

Would you like to:
1. Review existing components and enhance the design
2. Start a fresh design (ignoring existing code)
3. Cancel

> [User selects option]
```

### Example 3: Design for Existing Package
```
User: /design-package

Claude: [After gathering requirements]

Design document created: ./accmgt-package-design.md

Summary:
- Package: Account Management Suite
- Namespace: accmgt
- Features: 5 key features documented
- Pillars: Trusted (primary), Connected (secondary)
- Next: Review design and run /scaffold-package
```

## Design Document Usage

The generated design document serves as:

1. **Blueprint for Implementation:** Developers reference this during coding
2. **Architecture Documentation:** Stakeholders understand the design decisions
3. **Security Review:** Security teams validate compliance and CRUD/FLS strategy
4. **Onboarding Reference:** New team members understand the package architecture
5. **Release Documentation:** Included with package for subscribers

The design document follows a standard structure that scales from small packages to large enterprise solutions and includes all relevant Well Architected Framework considerations.
