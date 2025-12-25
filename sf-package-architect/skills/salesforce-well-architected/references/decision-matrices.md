# Well Architected Decision Matrices

## Overview

This reference provides scoring frameworks and decision matrices for evaluating architectural decisions across all five Well Architected pillars. Use these matrices to make data-driven choices and validate architecture compliance.

## Architecture Scoring Framework

### Overall Package Score

Calculate overall Well Architected compliance:

**Formula:**
```
Overall Score = (Trusted + Easy + Adaptable + Composable + Connected) / 5
```

**Thresholds:**
- 90-100%: Excellent - Production ready
- 75-89%: Good - Minor improvements needed
- 60-74%: Fair - Significant improvements required
- <60%: Poor - Architecture needs redesign

### Pillar Scoring

Each pillar scores 0-100% based on compliance with key criteria:

**Trusted (0-100%):**
| Criteria | Weight | Pass/Fail |
|----------|--------|-----------|
| All classes declare sharing | 15% | Yes/No |
| CRUD/FLS enforced | 25% | Yes/No |
| Input validation | 15% | Yes/No |
| Error handling | 10% | Yes/No |
| Test coverage >90% | 25% | Yes/No |
| No security vulnerabilities | 10% | Yes/No |

**Easy (0-100%):**
| Criteria | Weight | Pass/Fail |
|----------|--------|-----------|
| SLDS compliance | 20% | Yes/No |
| Page load <3s | 25% | Yes/No |
| Keyboard accessible | 15% | Yes/No |
| Screen reader support | 15% | Yes/No |
| Mobile responsive | 15% | Yes/No |
| Error messages clear | 10% | Yes/No |

**Adaptable (0-100%):**
| Criteria | Weight | Pass/Fail |
|----------|--------|-----------|
| No SOQL/DML in loops | 30% | Yes/No |
| Bulkified code | 25% | Yes/No |
| Configuration over code | 15% | Yes/No |
| Governor limits safe | 20% | Yes/No |
| Upgrade compatible | 10% | Yes/No |

**Composable (0-100%):**
| Criteria | Weight | Pass/Fail |
|----------|--------|-----------|
| Layered architecture | 25% | Yes/No |
| Separation of concerns | 20% | Yes/No |
| Reusable components | 20% | Yes/No |
| Standard interfaces | 15% | Yes/No |
| Invocable methods | 10% | Yes/No |
| Modular design | 10% | Yes/No |

**Connected (0-100%):**
| Criteria | Weight | Pass/Fail |
|----------|--------|-----------|
| REST APIs designed | 20% | Yes/No |
| API documentation | 15% | Yes/No |
| Named Credentials | 15% | Yes/No |
| Platform Events | 15% | Yes/No |
| Error handling | 15% | Yes/No |
| Integration monitoring | 10% | Yes/No |
| API versioning | 10% | Yes/No |

## Common Decision Matrices

### Decision 1: Build Custom vs. Use Platform Feature

**Scenario:** Need functionality - build custom or use platform?

| Factor | Custom Code | Platform Feature | Winner |
|--------|-------------|------------------|--------|
| **Trusted** | More security surface area | Salesforce-maintained security | Platform |
| **Easy** | Custom learning curve | Familiar to admins | Platform |
| **Adaptable** | Hard to change | Configurable | Platform |
| **Composable** | Potential duplication | Standard building blocks | Platform |
| **Connected** | Custom integration | Standard APIs | Platform |
| **Effort** | High development time | Low/no development | Platform |
| **Flexibility** | Fully customizable | Limited to platform capabilities | Custom |

**Decision Framework:**
1. Check if platform feature exists
2. Assess if platform feature meets 80% of requirements
3. If yes → use platform feature
4. If no → evaluate custom vs. AppExchange
5. Only build custom if neither platform nor AppExchange work

**Example:**
- Need to send emails → Use Email Templates (platform)
- Need complex approval process → Use Approval Processes (platform)
- Need unique workflow logic → Consider Flow Builder before Apex
- Need very specific business logic → Custom Apex (justified)

### Decision 2: Synchronous vs. Asynchronous Processing

**Scenario:** Process data - real-time or async?

| Factor | Synchronous | Asynchronous | Recommendation |
|--------|-------------|--------------|----------------|
| **Trusted** | Immediate error feedback | Retry mechanisms | Depends on use case |
| **Easy** | Instant user feedback | Background processing | Synchronous for <3s operations |
| **Adaptable** | Governor limits (10s CPU) | Higher limits (60s CPU) | Async for bulk/long operations |
| **Composable** | Simple flow | Event-driven patterns | Both have use cases |
| **Connected** | Immediate response | Better for integrations | Async for external calls |

**Decision Tree:**

```
Does operation take >3 seconds?
├─ Yes → Asynchronous (Future/Queueable/Batch)
└─ No
   └─ Does it process >200 records?
      ├─ Yes → Asynchronous (Batch)
      └─ No
         └─ Does it call external system?
            ├─ Yes → Asynchronous (Future/Queueable)
            └─ No → Synchronous
```

**Patterns:**

**Synchronous:**
```apex
// User expects immediate result
// Operation <3 seconds
// <200 records
public static Account createAccount(Account acc) {
    insert acc;
    return acc; // Immediate return
}
```

**Future (Simple async):**
```apex
// External callout
// Fire and forget
@future(callout=true)
public static void sendNotification(String message) {
    HttpRequest req = new HttpRequest();
    // Make callout
}
```

**Queueable (Complex async with chaining):**
```apex
// Multi-step processing
// Need to chain operations
public class ProcessAccounts implements Queueable {
    private List<Account> accounts;

    public void execute(QueueableContext context) {
        // Process accounts
        if (needsMoreProcessing()) {
            System.enqueueJob(new ProcessAccountsPhase2(accounts));
        }
    }
}
```

**Batch (Large data volumes):**
```apex
// >200 records
// Complex processing per record
public class ProcessAccountsBatch implements Database.Batchable<SObject> {
    public Database.QueryLocator start(Database.BatchableContext bc) {
        return Database.getQueryLocator([SELECT Id FROM Account]);
    }

    public void execute(Database.BatchableContext bc, List<Account> scope) {
        // Process up to 200 at a time
    }

    public void finish(Database.BatchableContext bc) {
        // Completion logic
    }
}
```

### Decision 3: Trigger vs. Flow vs. Process Builder

**Scenario:** Need automation - which tool?

| Factor | Trigger | Flow | Process Builder |
|--------|---------|------|-----------------|
| **Trusted** | Full control | Limited logic | Limited logic |
| **Easy** | Developer-only | Admin-friendly | Admin-friendly |
| **Adaptable** | Bulkified | Auto-bulkified | Auto-bulkified |
| **Composable** | Reusable in code | Invocable from anywhere | Invocable from anywhere |
| **Connected** | Full Apex power | Platform Events | Limited |
| **Complexity** | Any complexity | Simple-moderate | Simple |
| **Status** | Active | Active | Deprecated |

**Decision Matrix:**

```
Is it simple field update or email?
├─ Yes → Flow (Record-Triggered)
└─ No
   └─ Does it need complex logic or SOQL?
      ├─ Yes → Trigger (with handler framework)
      └─ No
         └─ Does admin need to modify it?
            ├─ Yes → Flow
            └─ No → Trigger
```

**Never use Process Builder** - it's deprecated. Migrate to Flow.

**Example Scenarios:**

| Scenario | Tool | Rationale |
|----------|------|-----------|
| Update field when status changes | Flow | Simple, admin-configurable |
| Send email when case created | Flow | No code needed |
| Complex validation across objects | Trigger | Requires SOQL and business logic |
| Call external API | Trigger + Future | Async callout needed |
| Calculate complex formula | Trigger | Complex Apex logic |
| Create related records | Flow | Declarative, simple |

### Decision 4: Monolithic vs. Modular Architecture

**Scenario:** Structure package - one large module or many small modules?

| Factor | Monolithic | Modular |
|--------|------------|---------|
| **Trusted** | Larger attack surface | Isolated security boundaries |
| **Easy** | Simple deployment | Clear interfaces |
| **Adaptable** | Harder to update | Independent updates |
| **Composable** | Tight coupling | Loose coupling |
| **Connected** | Internal dependencies | API-driven integration |
| **Initial Effort** | Lower | Higher |
| **Long-term Maintenance** | Higher | Lower |

**Recommendation:** **Modular** for managed packages

**Module Boundaries:**

```
CorePackage/
├── Domain/
│   ├── AccountDomain.cls
│   ├── OpportunityDomain.cls
│   └── ...
├── Services/
│   ├── AccountService.cls
│   ├── OpportunityService.cls
│   └── ...
├── Selectors/
│   ├── AccountsSelector.cls
│   ├── OpportunitiesSelector.cls
│   └── ...
└── Utilities/
    ├── Logger.cls
    ├── ConfigManager.cls
    └── ...
```

**Benefits:**
- Each module tests independently
- Clear responsibilities
- Easier to onboard new developers
- Simpler to extend

### Decision 5: Custom Metadata vs. Custom Settings vs. Hierarchy Custom Settings

**Scenario:** Need configuration - which storage?

| Factor | Custom Metadata | Custom Settings | Hierarchy Custom Settings |
|--------|-----------------|-----------------|---------------------------|
| **Trusted** | Metadata API | Data API | Data API |
| **Easy** | Declarative | Declarative | Declarative |
| **Adaptable** | Deployable | Not deployable | Not deployable |
| **Composable** | Protected type | SObject | SObject |
| **Connected** | Metadata API | REST/SOAP API | REST/SOAP API |
| **Packaging** | Full support | Full support | Full support |
| **User Override** | No | No | Yes (org/profile/user) |

**Decision Tree:**

```
Do users/profiles need different values?
├─ Yes → Hierarchy Custom Settings
└─ No
   └─ Does config need to deploy across orgs?
      ├─ Yes → Custom Metadata
      └─ No → Custom Settings (list)
```

**Examples:**

**Custom Metadata (Preferred for most cases):**
```apex
// Configuration that deploys
// API endpoints, feature flags, business rules
Integration_Config__mdt config = [
    SELECT Endpoint__c, Timeout__c
    FROM Integration_Config__mdt
    WHERE DeveloperName = 'Production'
    LIMIT 1
];
```

**Hierarchy Custom Settings:**
```apex
// User/profile-specific configuration
// Permissions, limits, preferences
User_Settings__c settings = User_Settings__c.getInstance();
Integer maxRecords = Integer.valueOf(settings.Max_Records__c);
```

**Custom Settings (Legacy, avoid for new development):**
```apex
// Simple list-based config
// Migrate to Custom Metadata when possible
```

## Trade-off Analysis Template

Use this template to evaluate architectural decisions:

### Decision: [Name]

**Context:**
- Current situation
- Problem to solve
- Constraints

**Options:**

**Option A: [Name]**
- Trusted: [Impact]
- Easy: [Impact]
- Adaptable: [Impact]
- Composable: [Impact]
- Connected: [Impact]
- Effort: [Estimate]
- Pros: [List]
- Cons: [List]

**Option B: [Name]**
- [Same structure]

**Recommendation:**
- Chosen option: [A/B]
- Rationale: [Why]
- Risks: [What could go wrong]
- Mitigation: [How to handle risks]

**Example:**

### Decision: Data Access Layer Pattern

**Context:**
- Need consistent data access across package
- Multiple developers contributing
- Security must be enforced

**Options:**

**Option A: Direct SOQL in Services**
- Trusted: ⚠️ Security checks duplicated
- Easy: ✅ Simple to understand
- Adaptable: ⚠️ Hard to change queries
- Composable: ❌ Code duplication
- Connected: ✅ No impact
- Effort: Low
- Pros: Quick to implement, no abstraction
- Cons: Code duplication, inconsistent security

**Option B: Selector Layer (fflib pattern)**
- Trusted: ✅ Security centralized
- Easy: ⚠️ Learning curve for pattern
- Adaptable: ✅ Easy to modify queries
- Composable: ✅ Reusable across services
- Connected: ✅ Clear API for data access
- Effort: Medium
- Pros: DRY, centralized security, testable
- Cons: More classes, initial setup time

**Recommendation:**
- Chosen: Option B (Selector Layer)
- Rationale: Better long-term maintainability, security enforcement
- Risks: Initial learning curve for team
- Mitigation: Document pattern, provide examples

## Release Readiness Checklist

Before releasing a managed package, validate against all pillars:

### Trusted
- [ ] All Apex classes have sharing mode declared
- [ ] CRUD/FLS checked in all data access
- [ ] Input validation implemented
- [ ] No hardcoded credentials
- [ ] Test coverage >90%
- [ ] Security review passed

### Easy
- [ ] All LWC components SLDS-compliant
- [ ] Page load times <3 seconds
- [ ] Keyboard navigation works
- [ ] Screen reader compatible
- [ ] Mobile responsive
- [ ] User documentation complete

### Adaptable
- [ ] No SOQL/DML in loops
- [ ] Code is bulkified
- [ ] Governor limits safe
- [ ] Configuration via Custom Metadata
- [ ] Upgrade path documented

### Composable
- [ ] Layered architecture implemented
- [ ] Clear separation of concerns
- [ ] Reusable components identified
- [ ] Standard interfaces used
- [ ] Invocable methods for Flow integration

### Connected
- [ ] REST APIs documented
- [ ] Authentication via Named Credentials
- [ ] Platform Events implemented where needed
- [ ] Error handling for integrations
- [ ] Integration monitoring enabled

### Overall
- [ ] All pillar scores >70%
- [ ] Overall score >75%
- [ ] Breaking changes documented
- [ ] Release notes complete

## Continuous Improvement

Architecture is never "done." Regularly reassess:

**Quarterly Reviews:**
- Score package against all pillars
- Identify lowest-scoring areas
- Plan improvements

**After Salesforce Releases:**
- Review new platform features
- Identify custom code that can be replaced
- Update patterns to leverage new capabilities

**Before Major Features:**
- Validate new feature against all pillars
- Ensure consistency with existing architecture
- Update architectural documentation

**Post-Release:**
- Gather customer feedback
- Analyze support tickets for architectural issues
- Plan architecture improvements for next version

Use these decision matrices and scoring frameworks to maintain high architectural standards throughout your managed package lifecycle.
