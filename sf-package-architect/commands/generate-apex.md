---
name: generate-apex
description: Generate Apex class or trigger with enterprise patterns, security, and corresponding test class
argument-hint: ""
allowed-tools:
  - AskUserQuestion
  - Write
  - Read
---

# Instructions FOR Claude

When this command is invoked, guide the user through generating production-ready Apex code following enterprise patterns, with automatic test class generation.

## Overview

This command provides an interactive wizard to create:
1. **Apex Classes/Triggers** with proper security, documentation, and error handling
2. **Corresponding Test Classes** with setup, positive/negative cases, and bulk scenarios
3. **Both files saved** to `force-app/main/default/classes/`

## Execution Flow

### Step 1: Read Configuration

Read project settings from `.claude/sf-package-architect.local.md`:

1. Use `Read` to load configuration:
   ```
   .claude/sf-package-architect.local.md
   ```

2. Extract YAML frontmatter for:
   - `namespace` - Package namespace prefix (for naming conventions)
   - `apiVersion` - Target API version
   - `packages[0]` - Primary package info

3. If file not found, ask user for basic settings:
   - Namespace (e.g., "mypkg")
   - API version (default: "62.0")

### Step 2: Gather Component Requirements

Use `AskUserQuestion` to collect component details sequentially:

#### 2.1 Component Type
```
Q1: "What type of Apex component do you want to create?"
   Options:
     1. Class - Apex class (Service, Domain, Selector, Utility)
     2. Trigger - Apex trigger with handler
     3. Batch - Batch Apex for bulk operations
     4. Schedulable - Schedulable Apex for scheduled jobs
     5. Queueable - Queueable Apex for async operations
     6. Invocable - Invocable action for Flow integration
   Default: "Class"
   Store as: component_type
```

#### 2.2 Pattern Type (if Class selected)
```
Q2: "Which pattern would you like to use?"
   Options (if component_type == "Class"):
     1. Service - Service layer (business logic orchestration)
     2. Domain - Domain layer (business rules for single SObject)
     3. Selector - Selector layer (SOQL queries and data access)
     4. Utility - Utility layer (shared helper methods)
   Default: "Service"
   Store as: pattern_type
```

#### 2.3 Component Name and SObject
```
Q3: "What is the name of your component? (e.g., AccountService, ContactTrigger)"
   Expected: Class/trigger name
   Store as: component_name
   Validation: Must start with letter, alphanumeric + underscores only

Q4: "What SObject does this component interact with primarily? (e.g., Account, Contact, Opportunity)"
   Expected: SObject name
   Default: "Account" (if not applicable, use "N/A")
   Store as: sobject_name
```

#### 2.4 Component Features
```
Q5: "What are the main responsibilities of this component? (comma-separated)"
   Examples:
     - For Service: "Create accounts, validate business rules, send notifications"
     - For Domain: "Validate name field, calculate account value, enforce status transitions"
     - For Selector: "Query by ID, query by status, query recent records"
     - For Utility: "Format dates, validate emails, generate unique IDs"
   Expected: Comma-separated list
   Store as: responsibilities

Q6: "Do you need CRUD/FLS security checks? (yes/no)"
   Expected: "yes" or "no"
   Default: "yes"
   Store as: needs_security_checks

Q7: "Will this component handle errors? (yes/no)"
   Expected: "yes" or "no"
   Default: "yes"
   Store as: needs_error_handling
```

#### 2.5 Test Configuration
```
Q8: "Generate test data factory methods? (yes/no)"
   Expected: "yes" or "no"
   Default: "yes"
   Store as: include_test_factory

Q9: "Include bulk test scenario (200 records)? (yes/no)"
   Expected: "yes" or "no"
   Default: "yes"
   Store as: include_bulk_test

Q10: "Include security/permissions testing? (yes/no)"
   Expected: "yes" or "no"
   Default: "yes"
   Store as: include_security_test
```

### Step 3: Generate Apex Class/Trigger

Based on component_type and pattern_type, generate appropriate code:

#### For Service Pattern:
```apex
/**
 * Service layer for [SObject_Name] business logic orchestration
 *
 * Responsibilities:
 * - [responsibility 1]
 * - [responsibility 2]
 *
 * @author [Author name from git config if available, else "Developer"]
 * @date [Current date]
 * @version 1.0
 *
 * Security: with sharing enforces user-mode security for CRUD/FLS checks
 */
public with sharing class [ComponentName] {

    /**
     * [Responsibility 1 - method name]
     *
     * @param [parameter] [description]
     * @return [return type] [description]
     * @throws [Exception type] if [condition]
     */
    public static [ReturnType] [methodName]([ParamType] [param]) {
        try {
            // Validate input
            if ([param] == null) {
                throw new IllegalArgumentException('[Param] is required');
            }

            // Business logic implementation
            // TODO: Implement [responsibility 1]

            return [result];
        } catch (Exception e) {
            throw new ServiceException('Error in [methodName]: ' + e.getMessage(), e);
        }
    }

    /**
     * Custom exception for service layer
     */
    public class ServiceException extends Exception {
        public ServiceException(String message, Exception rootCause) {
            this(message + ' (Caused by: ' + rootCause.getTypeName() + ')');
        }
    }
}
```

#### For Domain Pattern:
```apex
/**
 * Domain layer for [SObject_Name] business rules
 *
 * Responsibilities:
 * - [responsibility 1]
 * - [responsibility 2]
 *
 * Implements: Validation, calculation, and business rule enforcement for [SObject_Name]
 *
 * @author [Author]
 * @date [Date]
 * @version 1.0
 */
public with sharing class [ComponentName] {

    private List<[SObjectName]> records;

    /**
     * Constructor - accepts records for bulkified processing
     *
     * @param records List of records to process
     */
    public [ComponentName](List<[SObjectName]> records) {
        this.records = records;
    }

    /**
     * Validate [responsibility 1]
     *
     * @throws IllegalArgumentException if validation fails
     */
    public void validate[Responsibility1]() {
        for ([SObjectName] record : records) {
            if (String.isBlank(record.Name)) {
                record.addError('Name is required');
            }
            // TODO: Add validation logic
        }
    }

    /**
     * Calculate derived fields
     */
    public void calculateFields() {
        for ([SObjectName] record : records) {
            // TODO: Implement field calculation logic
        }
    }
}
```

#### For Selector Pattern:
```apex
/**
 * Selector layer for [SObject_Name] data access
 *
 * Encapsulates all SOQL queries for [SObject_Name]. Centralizes query logic,
 * enforces security, and prevents query duplication.
 *
 * @author [Author]
 * @date [Date]
 * @version 1.0
 */
public with sharing class [ComponentName] {

    /**
     * Get commonly queried fields for [SObject_Name]
     *
     * @return Set of field names to include in queries
     */
    private static Set<String> getDefaultFields() {
        return new Set<String>{
            'Id',
            'Name',
            'CreatedDate',
            'LastModifiedDate'
            // TODO: Add additional fields as needed
        };
    }

    /**
     * Query [SObject_Name] records by ID
     *
     * @param recordIds Set of record IDs to query
     * @return List of [SObject_Name] records
     */
    public List<[SObjectName]> selectById(Set<Id> recordIds) {
        return [
            SELECT Id, Name
            FROM [SObject_Name]
            WHERE Id IN :recordIds
            WITH SECURITY_ENFORCED
            LIMIT 10000
        ];
    }

    /**
     * Query [SObject_Name] records by [Field]
     *
     * @param [fieldValues] Set of [field] values
     * @return List of matching [SObject_Name] records
     */
    public List<[SObjectName]> selectBy[Field](Set<String> [fieldValues]) {
        return [
            SELECT Id, Name
            FROM [SObject_Name]
            WHERE [Field] IN :[fieldValues]
            WITH SECURITY_ENFORCED
            LIMIT 10000
        ];
    }
}
```

#### For Utility Pattern:
```apex
/**
 * Utility class for common [SObject_Name] helper methods
 *
 * Responsibilities:
 * - [responsibility 1]
 * - [responsibility 2]
 *
 * Usage: Can be called from service, domain, or trigger handlers
 *
 * @author [Author]
 * @date [Date]
 * @version 1.0
 */
public with sharing class [ComponentName] {

    /**
     * [Utility method 1 description]
     *
     * @param [param] [description]
     * @return [description]
     */
    public static [ReturnType] [methodName]([ParamType] [param]) {
        if ([param] == null) {
            throw new IllegalArgumentException('[Param] is required');
        }

        // TODO: Implement utility logic
        return [result];
    }
}
```

#### For Trigger:
```apex
/**
 * Trigger for [SObject_Name] DML operations
 *
 * Handles:
 * - [responsibility 1]
 * - [responsibility 2]
 *
 * Note: Delegates business logic to [SObjectName]Domain class
 *
 * @author [Author]
 * @date [Date]
 * @version 1.0
 */
trigger [ComponentName] on [SObjectName] (
    before insert,
    before update,
    before delete,
    after insert,
    after update,
    after delete,
    after undelete
) {
    switch on Trigger.operationType() {
        when BEFORE_INSERT {
            new [SObjectName]Domain(Trigger.new).validate();
            new [SObjectName]Domain(Trigger.new).calculateFields();
        }
        when BEFORE_UPDATE {
            new [SObjectName]Domain(Trigger.new).validate();
            new [SObjectName]Domain(Trigger.new).calculateFields();
        }
        when BEFORE_DELETE {
            // Validate before delete
        }
        when AFTER_INSERT {
            // Handle after insert logic (e.g., create related records)
        }
        when AFTER_UPDATE {
            // Handle after update logic
        }
        when AFTER_DELETE {
            // Handle after delete logic
        }
        when AFTER_UNDELETE {
            // Handle after undelete logic
        }
    }
}
```

#### For Batch:
```apex
/**
 * Batch Apex for [responsibility description]
 *
 * Processes large data volumes asynchronously to avoid governor limits.
 *
 * Usage: System.scheduleBatch(new [ComponentName](), '[ComponentName]', 1);
 *
 * @author [Author]
 * @date [Date]
 * @version 1.0
 */
public with sharing class [ComponentName] implements Database.Batchable<SObject>, Database.Stateful {

    private Integer successCount = 0;
    private Integer failureCount = 0;

    /**
     * Batch start - define the query scope
     */
    public Database.QueryLocator start(Database.BatchableContext context) {
        return Database.getQueryLocator(
            'SELECT Id, Name FROM [SObject_Name] WHERE CreatedDate = THIS_YEAR'
        );
    }

    /**
     * Execute batch - process records in scope
     */
    public void execute(Database.BatchableContext context, List<[SObjectName]> records) {
        List<[SObjectName]> recordsToUpdate = new List<[SObjectName]>();

        for ([SObjectName] record : records) {
            try {
                // Process record
                // TODO: Implement batch processing logic
                recordsToUpdate.add(record);
            } catch (Exception e) {
                failureCount++;
                System.debug(LoggingLevel.ERROR, 'Error processing record: ' + e.getMessage());
            }
        }

        // Perform DML with partial success handling
        if (!recordsToUpdate.isEmpty()) {
            Database.SaveResult[] results = Database.update(recordsToUpdate, false);
            handleSaveResults(results);
        }
    }

    /**
     * Finish batch - send notification
     */
    public void finish(Database.BatchableContext context) {
        System.debug('Batch complete. Success: ' + successCount + ', Failures: ' + failureCount);
        // TODO: Send completion notification if needed
    }

    /**
     * Handle DML save results for error tracking
     */
    private void handleSaveResults(Database.SaveResult[] results) {
        for (Database.SaveResult result : results) {
            if (result.isSuccess()) {
                successCount++;
            } else {
                failureCount++;
                for (Database.Error error : result.getErrors()) {
                    System.debug(LoggingLevel.ERROR, 'DML Error: ' + error.getMessage());
                }
            }
        }
    }
}
```

#### For Schedulable:
```apex
/**
 * Schedulable Apex for [responsibility description]
 *
 * Scheduled job that executes on a defined schedule.
 *
 * Usage: System.schedule('[ComponentName]', 'cron expression', new [ComponentName]());
 * Cron Example: '0 0 1 * * ?' (1 AM daily)
 *
 * @author [Author]
 * @date [Date]
 * @version 1.0
 */
public with sharing class [ComponentName] implements Schedulable {

    /**
     * Execute scheduled job
     */
    public void execute(SchedulableContext context) {
        try {
            // TODO: Implement scheduled logic or enqueue Batch Apex
            System.debug('Executing scheduled job: [ComponentName]');
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'Scheduled job error: ' + e.getMessage());
        }
    }
}
```

#### For Queueable:
```apex
/**
 * Queueable Apex for asynchronous [responsibility description]
 *
 * Executes asynchronously with full governor limits. Can be chained for sequential execution.
 *
 * Usage: System.enqueueJob(new [ComponentName](data));
 *
 * @author [Author]
 * @date [Date]
 * @version 1.0
 */
public with sharing class [ComponentName] implements Queueable {

    private List<[SObjectName]> records;

    /**
     * Constructor
     */
    public [ComponentName](List<[SObjectName]> records) {
        this.records = records;
    }

    /**
     * Execute async operation
     */
    public void execute(QueueableContext context) {
        try {
            // TODO: Implement async processing logic
            System.debug('Processing ' + records.size() + ' records asynchronously');

            // Example: Chain next job if needed
            // if (shouldChain) {
            //     System.enqueueJob(new [ComponentName](nextBatch));
            // }
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'Queueable error: ' + e.getMessage());
        }
    }
}
```

#### For Invocable:
```apex
/**
 * Invocable action for [responsibility description]
 *
 * Exposes business logic to Salesforce Flows via @InvocableMethod.
 * Can be called from Screen Flows, Autolaunched Flows, and Process Builder.
 *
 * Usage in Flow: Add action step and map input/output variables
 *
 * @author [Author]
 * @date [Date]
 * @version 1.0
 */
public with sharing class [ComponentName] {

    /**
     * Invocable method for [responsibility]
     *
     * @param requests List of invocation requests
     * @return List of results with status and messages
     */
    @InvocableMethod(
        label='[Component Display Name]'
        description='[Detailed description of what this action does]'
        category='[SObject Name]'
    )
    public static List<Result> invoke(List<Request> requests) {
        List<Result> results = new List<Result>();

        try {
            for (Request request : requests) {
                Result result = new Result();

                // TODO: Implement invocable logic
                result.success = true;
                result.message = '[SObject Name] processed successfully';

                results.add(result);
            }
        } catch (Exception e) {
            Result failureResult = new Result();
            failureResult.success = false;
            failureResult.message = 'Error: ' + e.getMessage();
            results.add(failureResult);
        }

        return results;
    }

    /**
     * Invocable input request wrapper
     */
    public class Request {
        @InvocableVariable(required=true label='Record ID')
        public String recordId;

        // TODO: Add additional input variables
    }

    /**
     * Invocable result wrapper
     */
    public class Result {
        @InvocableVariable(label='Success Status')
        public Boolean success;

        @InvocableVariable(label='Result Message')
        public String message;

        @InvocableVariable(label='Processed Record ID')
        public String recordId;
    }
}
```

### Step 4: Generate Test Class

Generate comprehensive test class with:
- `@isTest` annotation
- Test setup with factory methods
- Positive test cases
- Negative test cases
- Bulk test (if applicable)
- Security/permission tests (if applicable)

```apex
/**
 * Test class for [ComponentName]
 *
 * Coverage: [Component responsibilities]
 *
 * @author [Author]
 * @date [Date]
 * @version 1.0
 */
@isTest
private class [ComponentName]Test {

    /**
     * Test setup - runs before all test methods
     * Creates reusable test data
     */
    @TestSetup
    static void setup() {
        // Create test [SObject_Name] records
        List<[SObjectName]> testRecords = createTest[SObjectName]Records(5);
        insert testRecords;
    }

    /**
     * Test positive scenario - [responsibility 1 successful execution]
     */
    @isTest
    static void testPositiveCase_[Scenario]_Success() {
        // Arrange
        List<[SObjectName]> records = [SELECT Id, Name FROM [SObject_Name] LIMIT 5];
        System.assertEquals(5, records.size(), 'Setup should create 5 records');

        // Act
        Test.startTest();
        [ComponentName].[methodName](records[0]);
        Test.stopTest();

        // Assert
        List<[SObjectName]> results = [SELECT Id, Name FROM [SObject_Name]];
        System.assertEquals(5, results.size(), 'Record count should remain 5');
        // TODO: Add specific assertions
    }

    /**
     * Test negative scenario - [responsibility 1 with invalid input]
     */
    @isTest
    static void testNegativeCase_[Scenario]_Failure() {
        // Arrange
        [SObjectName] invalidRecord = new [SObjectName](Name = '');

        // Act & Assert
        Test.startTest();
        try {
            [ComponentName].[methodName](invalidRecord);
            System.assert(false, 'Should throw exception for invalid input');
        } catch (Exception e) {
            System.assert(e.getMessage().contains('[Expected error message]'), 'Error message mismatch');
        }
        Test.stopTest();
    }

    /**
     * Test bulk scenario - process 200 records
     */
    @isTest
    static void testBulkProcessing_LargeDataSet_Success() {
        // Arrange
        List<[SObjectName]> bulkRecords = createTest[SObjectName]Records(200);
        insert bulkRecords;

        // Act
        Test.startTest();
        [ComponentName].[methodName](bulkRecords);
        Test.stopTest();

        // Assert
        List<[SObjectName]> results = [SELECT Id FROM [SObject_Name]];
        System.assertEquals(205, results.size(), 'Should have 205 records total (5 from setup + 200 new)');
    }

    /**
     * Test security - verify CRUD/FLS enforcement
     * Runs as user without access to verify security checks
     */
    @isTest
    static void testSecurity_WithoutAccess_Denied() {
        // Arrange - Create user without field access
        // Note: This test should verify security implementation

        // Act & Assert
        System.runAs(createUserWithoutAccess()) {
            try {
                List<[SObjectName]> records = [
                    SELECT Id, Name FROM [SObject_Name]
                    WITH SECURITY_ENFORCED
                    LIMIT 1
                ];
                // If restricted fields present, query should fail
            } catch (System.QueryException e) {
                System.assert(e.getMessage().contains('SECURITY_ENFORCED'), 'Should enforce FLS');
            }
        }
    }

    /**
     * Test factory - create test [SObject_Name] records
     */
    private static List<[SObjectName]> createTest[SObjectName]Records(Integer count) {
        List<[SObjectName]> records = new List<[SObjectName]>();
        for (Integer i = 0; i < count; i++) {
            records.add(new [SObjectName](
                Name = 'Test [SObjectName] ' + i
                // TODO: Add additional fields as needed
            ));
        }
        return records;
    }

    /**
     * Test utility - create user without field access
     * Note: Adjust based on your org's permission model
     */
    private static User createUserWithoutAccess() {
        // TODO: Create and return user with restricted permissions
        return null;
    }
}
```

### Step 5: Save Generated Files

Use `Write` tool to save both files:

1. **Save Apex Class/Trigger:**
   ```
   File: force-app/main/default/classes/[ComponentName].cls
   ```

2. **Save Test Class:**
   ```
   File: force-app/main/default/classes/[ComponentName]Test.cls
   ```

Create parent directories if needed.

### Step 6: Summary Output

Display completion summary:

```
========================================
Apex Component Generated Successfully!
========================================

Component Type: [Type]
Pattern: [Pattern]
Component Name: [ComponentName]
SObject: [SObjectName]

Files Created:
✓ force-app/main/default/classes/[ComponentName].cls
✓ force-app/main/default/classes/[ComponentName]Test.cls

Security:
✓ With sharing declaration
✓ CRUD/FLS security placeholders
✓ Error handling patterns
✓ Input validation

Test Coverage:
✓ Test setup with data factory
✓ Positive test cases
✓ Negative test cases
[✓ Bulk test (200 records) - if enabled]
[✓ Security tests - if enabled]

Next Steps:
1. Review generated files
2. Replace TODO comments with actual implementation
3. Run tests with: sf apex run test --class [ComponentName]Test
4. Deploy with: sf project deploy start

========================================
```

## Pattern Selection Guide

### When to use Service Pattern:
- Orchestrating multi-object business processes
- Exposing public API for complex workflows
- Handling transactions and savepoints
- Coordinating domain classes

### When to use Domain Pattern:
- Encapsulating single-SObject business rules
- Validating records before DML
- Calculating derived fields
- Processing bulk record collections

### When to use Selector Pattern:
- Centralizing SOQL queries for an SObject
- Enforcing consistent security across queries
- Reducing query duplication
- Managing query limits

### When to use Utility Pattern:
- Shared helper methods used by multiple classes
- Formatting, validation, calculation functions
- Stateless operations
- Reusable algorithms

## Best Practices in Generated Code

1. **Security First:**
   - `with sharing` for CRUD/FLS enforcement
   - `WITH SECURITY_ENFORCED` in SOQL
   - Input validation on all parameters
   - Error handling with user-friendly messages

2. **Bulkification:**
   - Accept collections (`List<>`, `Set<Id>`) in all methods
   - No SOQL/DML in loops
   - Use maps for O(1) lookup performance

3. **Governor Limits:**
   - SOQL limit: 100 max per transaction
   - DML limit: 150 max per transaction
   - Heap size: 6MB sync, 12MB async
   - CPU time: 10,000ms sync, 60,000ms async

4. **Testing:**
   - 75% minimum coverage (aim for 100%)
   - Test positive and negative scenarios
   - Include bulk data scenarios
   - Verify security enforcement

5. **Documentation:**
   - Class-level documentation with @author, @date, @version
   - Method documentation with @param, @return, @throws
   - Clear comments explaining complex logic
   - TODO markers for implementation areas

## Common Implementation Patterns

### CRUD/FLS Check Pattern:
```apex
if (!Schema.sObjectType.[SObject].isCreateable()) {
    throw new SecurityException('Insufficient privileges');
}
```

### Bulkified Query Pattern:
```apex
Set<Id> recordIds = new Set<Id>();
for ([SObject] record : records) {
    recordIds.add(record.Id);
}
Map<Id, [SObject]> recordMap = new Map<Id, [SObject]>(
    [SELECT Id, Field FROM [SObject] WHERE Id IN :recordIds]
);
```

### Error Handling Pattern:
```apex
try {
    // Business logic
} catch (Exception e) {
    System.debug(LoggingLevel.ERROR, 'Error: ' + e.getMessage());
    throw new CustomException('User-friendly error message', e);
}
```

### Test Data Factory Pattern:
```apex
@TestSetup
static void setup() {
    List<[SObject]> records = createTestData(100);
    insert records;
}

private static List<[SObject]> createTestData(Integer count) {
    List<[SObject]> records = new List<[SObject]>();
    for (Integer i = 0; i < count; i++) {
        records.add(new [SObject](/* fields */));
    }
    return records;
}
```

## Error Handling

1. **Missing Configuration:**
   - If `.claude/sf-package-architect.local.md` not found, ask user for namespace and API version
   - Use sensible defaults (namespace: "pkg", apiVersion: "62.0")

2. **Invalid Input:**
   - Validate component names (alphanumeric + underscore, start with letter)
   - Validate SObject names against standard/common objects
   - Prompt for correction if invalid

3. **File Write Errors:**
   - Check if `force-app/main/default/classes/` directory exists
   - Create directory if needed
   - Show error if write fails

## Usage Examples

### Example 1: Create Service Class
```
User: /generate-apex

Claude: Welcome to the Apex Code Generator!

Q1: Component type?
> Class

Q2: Pattern type?
> Service

Q3: Component name?
> AccountManagementService

Q4: Primary SObject?
> Account

...

[Files created successfully]
✓ force-app/main/default/classes/AccountManagementService.cls
✓ force-app/main/default/classes/AccountManagementServiceTest.cls
```

### Example 2: Create Trigger with Handler
```
User: /generate-apex

Claude: Welcome to the Apex Code Generator!

Q1: Component type?
> Trigger

Q3: Trigger name?
> AccountTrigger

Q4: SObject?
> Account

...

[Files created successfully]
✓ force-app/main/default/classes/AccountTrigger.trigger
✓ force-app/main/default/classes/AccountTriggerTest.cls
```

### Example 3: Create Batch Apex
```
User: /generate-apex

Claude: Welcome to the Apex Code Generator!

Q1: Component type?
> Batch

Q3: Class name?
> AccountBatchProcessor

Q4: SObject?
> Account

...

[Files created successfully]
✓ force-app/main/default/classes/AccountBatchProcessor.cls
✓ force-app/main/default/classes/AccountBatchProcessorTest.cls
```

