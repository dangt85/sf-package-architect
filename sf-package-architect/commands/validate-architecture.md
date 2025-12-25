---
name: validate-architecture
description: Validate Salesforce package against all 5 Well Architected Framework pillars and report issues in checklist format
argument-hint: ""
allowed-tools:
  - Read
  - Glob
  - Grep
  - Bash
---

# Instructions FOR Claude

Validate the current Salesforce package against all 5 Well Architected Framework pillars: **Trusted**, **Easy**, **Adaptable**, **Composable**, **Connected**.

## Validation Workflow

1. **Discover Package Structure**: Identify source files and configuration
2. **Run Pillar Validations**: Execute checks for each of the 5 pillars
3. **Compile Issues**: Collect all issues found (no automatic fixes)
4. **Output Checklist**: Present results in checklist format with:
   - ✅ = Compliant (meets requirement)
   - ⚠️ = Warning (partial compliance or best practice violation)
   - ❌ = Failed (critical issue)

## Step 1: Discover Package Structure

Use Glob to find:
- All `.cls` files in `force-app/main/default/classes/`
- All `.trigger` files in `force-app/main/default/triggers/`
- All `.js/.html/.css` files in `force-app/main/default/lwc/`
- `sfdx-project.json` for configuration
- Test classes (files ending in `Test.cls`)

Store file lists for use in validation steps.

## Step 2: Validate Trusted Pillar

**Focus**: Security, reliability, compliance

### 2.1 Sharing Mode Declaration
For each `.cls` and `.trigger` file:
- Check that class declaration includes `with sharing`, `without sharing`, or `inherited sharing`
- Flag any class without explicit sharing declaration

```bash
# Pattern: Check for sharing declaration
# Look for: public with sharing | public without sharing | public inherited sharing
# Flag missing: public class X { (no sharing keyword)
```

### 2.2 CRUD/FLS Enforcement
For each `.cls` file:
- Search for DML operations: `insert`, `update`, `delete`, `upsert`
- Check if preceded by CRUD checks:
  - `Schema.sObjectType.ObjectName.isCreateable()` (insert)
  - `Schema.sObjectType.ObjectName.isUpdateable()` (update)
  - `Schema.sObjectType.ObjectName.isDeletable()` (delete)
- Check for `WITH SECURITY_ENFORCED` in SOQL queries
- Check for `Security.stripInaccessible()` usage where appropriate
- Check for field-level security checks: `.isCreateable()`, `.isUpdateable()`, `.isAccessible()`

```bash
# Pattern: Find DML without CRUD checks
# Look for: [SELECT.*FROM.*] without WITH SECURITY_ENFORCED
# Look for: insert/update/delete without Schema checks
```

### 2.3 Input Validation
For each `.cls` file:
- Check methods that accept user input (method parameters)
- Verify input validation patterns:
  - String length checks
  - Pattern matching (regex validation)
  - Email validation
  - SOQL injection prevention (no string concatenation in queries)
- Check for `String.escapeSingleQuotes()` when building SOQL
- Check `.js` files for XSS prevention (use `textContent` instead of `innerHTML`, `lightning-formatted-text`)

```bash
# Pattern: Find string concatenation in SOQL queries
# Look for: 'SELECT.*FROM.*WHERE.*+' (concatenation sign)
# Pattern: Validate email format in validators
```

### 2.4 Test Coverage
For each `.cls` file:
- Check if corresponding `Test.cls` file exists
- Grep test files for:
  - Positive test cases (success scenarios)
  - Negative test cases (error scenarios)
  - Edge case testing (bulk, null values, invalid data)
  - Security testing (permission checks with `System.runAs()`)
- Calculate rough coverage: # of test methods

```bash
# Pattern: Find @isTest methods
# Pattern: Look for test cases covering different scenarios
# Pattern: Check for System.runAs for permission testing
```

### 2.5 No Hardcoded Credentials
For all files:
- Search for hardcoded passwords, API keys, tokens
- Check for hardcoded endpoints (should use Named Credentials)
- Look for patterns: `password=`, `api_key=`, `secret=`, `token=`

```bash
# Pattern: Search for common credential patterns
# Look for: password | api_key | secret | token in code
# Exclude: in comments, test data factory
```

### 2.6 Error Handling
For each `.cls` file:
- Check for try-catch blocks in methods performing DML/SOQL
- Look for user-friendly error messages (not just exception stack traces)
- Check for transaction management (savepoints, rollback)

```bash
# Pattern: Find try-catch blocks
# Pattern: Check for AuraHandledException (user-friendly)
# Pattern: Look for Database.setSavepoint()
```

## Step 3: Validate Easy Pillar

**Focus**: UX/Accessibility, performance, intuitiveness

### 3.1 Lightning Design System (SLDS) Usage
For each `.html` file in `lwc/`:
- Check for SLDS class usage: `slds-`, `slds-button`, `slds-form`, etc.
- Flag custom CSS that duplicates SLDS functionality
- Verify use of Lightning Base Components (`lightning-*`)
- Check for responsive design classes: `slds-grid`, `slds-col`

```bash
# Pattern: Count SLDS classes: slds-*
# Pattern: Flag custom style= attributes on buttons, forms, etc.
# Pattern: Look for lightning- component usage
```

### 3.2 Accessibility (WCAG 2.1 AA)
For each `.html` and `.js` file in `lwc/`:
- Check for ARIA labels on interactive elements
- Verify keyboard accessibility: `tabindex`, `role` attributes
- Check for form label associations: `<label>` with `for` attribute
- Look for `aria-describedby`, `aria-label`, `aria-labelledby`
- Verify keyboard event handlers (`@keypress`, `@keydown`)

```bash
# Pattern: Find interactive elements without role/aria-label
# Pattern: Check <button>, <input>, custom [role=button] elements
# Pattern: Look for aria-* attributes
```

### 3.3 Performance Optimization
For each `.js` file in `lwc/`:
- Check for unnecessary DOM queries (should use template refs)
- Look for N+1 query patterns in loops
- Check wire decorators for proper caching
- Verify no synchronous operations in lifecycle hooks

For `.cls` files:
- Check for SOQL in loops (Adaptable overlap)
- Look for batch/queueable patterns for bulk operations

### 3.4 Error Messages
For each `.js` file in `lwc/`:
- Check error handling provides actionable messages
- Verify user-friendly error display (not raw exception)
- Look for error message translation/i18n

## Step 4: Validate Adaptable Pillar

**Focus**: Scalability, configuration, flexibility, no governor limit violations

### 4.1 SOQL/DML in Loops
For each `.cls` file:
- Search for SOQL queries inside loops: `for`, `while`, `do-while`
- Pattern: `for.*{.*[SELECT.*FROM` or `for.*{.*insert|update|delete`
- Search for DML operations inside loops
- Flag bulkification issues

```bash
# Pattern: Find SOQL queries in loops
# Look for: for.*{.*SELECT
# Look for: DML operations inside for/while loops
```

### 4.2 SOQL Query Optimization
For each `.cls` file:
- Check SOQL queries have `WHERE` clauses (not full table scans)
- Check SOQL queries have `LIMIT` clauses
- Look for selective filters (indexed fields: Id, Name, Email, etc.)
- Flag overly complex queries (subqueries within subqueries)
- Check for use of relationship queries vs multiple queries

```bash
# Pattern: Find SELECT without WHERE (full table scans)
# Pattern: Find SELECT without LIMIT
# Pattern: Count subqueries, flag excessive nesting
```

### 4.3 Bulk Operations & Asynchronous Processing
For each `.cls` file:
- Check for Batch Apex, Queueable, or Schedulable for bulk operations
- Look for `Database.insert(records, false)` for partial success handling
- Check for Platform Events usage
- Verify asynchronous patterns for long-running operations

```bash
# Pattern: Find implements Batchable, Queueable, Schedulable
# Pattern: Look for Database.insert/update with false parameter
# Pattern: Check for Platform Event publishing
```

### 4.4 Configuration Over Customization
For each `.cls` file:
- Check for Custom Metadata usage: `Metadata.CustomMetadata`, `Custom_Metadata__mdt`
- Check for Custom Settings usage: `Custom_Setting__c`
- Look for hardcoded values that should be configurable
- Flag monolithic classes that should have configuration points

```bash
# Pattern: Look for Custom_Metadata__mdt, Custom_Setting__c usage
# Pattern: Flag hardcoded numbers, strings in service classes
```

### 4.5 Version Upgrade Compatibility
For `.cls` files:
- Check for version-specific API usage (should be forward-compatible)
- Look for deprecated method usage warnings
- Check for use of latest patterns (modern Apex syntax)

## Step 5: Validate Composable Pillar

**Focus**: Modularity, separation of concerns, reusability, standard interfaces

### 5.1 Layered Architecture (Service/Domain/Selector)
For each `.cls` file:
- Identify class purpose from naming:
  - `*Service` = Service layer (orchestration)
  - `*Domain` = Domain layer (business rules)
  - `*Selector` = Selector layer (data access)
  - `*Controller` = Controller/entry point
  - `*Handler` = Trigger handler
- Check that Services don't contain SOQL queries (should use Selectors)
- Check that Selectors don't contain business logic
- Verify proper separation of concerns

```bash
# Pattern: Identify Service/Domain/Selector by class names
# Pattern: Check Services for SELECT queries (anti-pattern)
# Pattern: Check Domains have business rule methods
```

### 5.2 Reusable Components & Interfaces
For each `.cls` file:
- Check for global or public interfaces
- Look for `implements Callable`, `Queueable`, `Batchable`
- Check for Invocable methods for Flow integration
- Look for well-defined public APIs

For LWC:
- Check component file structure: `.html`, `.js`, `.css`, `.js-meta.xml`
- Verify public properties/methods are documented
- Check for composition: components extending base components

```bash
# Pattern: Find interfaces and implementations
# Pattern: Look for @InvocableMethod annotations
# Pattern: Check global classes as extension points
```

### 5.3 Platform Features vs Custom Code
For each `.cls` file:
- Look for flow invocation patterns (Flows over triggers)
- Check for process automation usage
- Verify use of declarative features where possible
- Flag unnecessary custom code

```bash
# Pattern: Check for trigger implementations (should use flows?)
# Pattern: Look for Invocable methods (Flow integration)
```

### 5.4 Component Composition (LWC)
For each `.html` file in `lwc/`:
- Check for component composition (using other custom components)
- Verify use of Lightning Base Components
- Check for prop drilling or overuse of data sharing
- Look for single responsibility principle

## Step 6: Validate Connected Pillar

**Focus**: Integration patterns, APIs, authentication, event-driven architecture

### 6.1 REST API Exposure
For each `.cls` file:
- Look for `@RestResource` annotation
- Check for proper HTTP method implementations: `@HttpGet`, `@HttpPost`, `@HttpPatch`, `@HttpDelete`
- Verify API documentation (comments with examples)
- Check for proper error handling and status codes

```bash
# Pattern: Find @RestResource classes
# Pattern: Check HTTP method implementations
# Pattern: Look for API response classes
```

### 6.2 Named Credentials
For each `.cls` file:
- Look for callout patterns (HTTP requests)
- Check if using Named Credentials: `named_credential`
- Flag hardcoded endpoints (should use Named Credentials)
- Verify authentication is not hardcoded

```bash
# Pattern: Find Http.request patterns
# Pattern: Check for 'https://' hardcoded URLs (anti-pattern)
# Pattern: Look for named credential usage in callouts
```

### 6.3 Callout Error Handling & Retry Logic
For each `.cls` file with callouts:
- Check for try-catch blocks around `Http.send()`
- Verify timeout handling
- Look for retry logic or circuit breaker patterns
- Check for meaningful error logging

```bash
# Pattern: Find Http.send() calls
# Pattern: Check for exception handling
# Pattern: Look for retry patterns (custom or framework)
```

### 6.4 Platform Events
For each `.cls` file:
- Look for Platform Event publishing: `EventBus.publish()`
- Check for Platform Event subscribers
- Verify event-driven patterns for decoupled communication
- Check for topics and subscriptions

```bash
# Pattern: Look for EventBus.publish
# Pattern: Find trigger handlers for platform events
# Pattern: Check for event-driven architecture patterns
```

### 6.5 API Versioning & Monitoring
For each `.cls` file with REST APIs:
- Check for API versioning in URL path: `/api/v1/`, `/api/v2/`
- Look for logging/monitoring of API calls
- Check for rate limiting awareness

```bash
# Pattern: Check @RestResource URL paths for versioning
# Pattern: Look for API logging/audit patterns
```

## Step 7: Compile Results & Output Checklist

After all validations, compile results into a comprehensive checklist:

```
# Salesforce Package Architecture Validation Report

## Overall Compliance Score
[Trusted: XX%] [Easy: XX%] [Adaptable: XX%] [Composable: XX%] [Connected: XX%]

## Trusted Pillar
- ✅/⚠️/❌ Sharing Mode Declaration (X/Y classes checked)
- ✅/⚠️/❌ CRUD/FLS Enforcement (X issues found)
- ✅/⚠️/❌ Input Validation (X issues found)
- ✅/⚠️/❌ Test Coverage (X% coverage target: >90%)
- ✅/⚠️/❌ No Hardcoded Credentials
- ✅/⚠️/❌ Error Handling & Reliability

## Easy Pillar
- ✅/⚠️/❌ SLDS Usage (X components checked)
- ✅/⚠️/❌ Accessibility - ARIA Labels (X issues)
- ✅/⚠️/❌ Accessibility - Keyboard Navigation (X issues)
- ✅/⚠️/❌ Performance Optimization
- ✅/⚠️/❌ User-Friendly Error Messages

## Adaptable Pillar
- ✅/⚠️/❌ No SOQL/DML in Loops (X issues)
- ✅/⚠️/❌ SOQL Query Optimization (X issues)
- ✅/⚠️/❌ Bulk Operations & Async (X classes)
- ✅/⚠️/❌ Configuration Over Customization
- ✅/⚠️/❌ Upgrade Compatibility

## Composable Pillar
- ✅/⚠️/❌ Layered Architecture (Service/Domain/Selector)
- ✅/⚠️/❌ Reusable Components & Interfaces
- ✅/⚠️/❌ Platform Features vs Custom Code
- ✅/⚠️/❌ Component Composition (LWC)

## Connected Pillar
- ✅/⚠️/❌ REST API Exposure & Documentation
- ✅/⚠️/❌ Named Credentials Usage
- ✅/⚠️/❌ Callout Error Handling & Retry Logic
- ✅/⚠️/❌ Platform Events
- ✅/⚠️/❌ API Versioning & Monitoring

## Issues Found

### Critical (❌) - Must Fix Before Release
[List each issue with file, line, and description]

### Warnings (⚠️) - Best Practice Violations
[List each issue with file, line, and description]

### Passed (✅) - No Issues
[List compliant categories]

## Recommendations
[Suggest improvements and next steps]
```

## Important Notes

- **Only Report Issues**: Do not automatically fix anything. Identify and report only.
- **Be Specific**: Include file names, line numbers, and exact issues found
- **Clear Messaging**: Make each issue actionable with specific guidance
- **Multiple File Support**: If validating multiple packages, separate reports by namespace
- **Pattern Matching**: Use regex patterns in grep for efficient searching
- **Context Matters**: Understand patterns - flag real issues, not false positives (e.g., `without sharing` intentionally used and documented)
