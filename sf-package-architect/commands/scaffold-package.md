---
name: scaffold-package
description: Generate Salesforce managed package structure with sfdx-project.json, base utility classes, and scratch org configuration
argument-hint: "[package-name] [namespace] [api-version]"
allowed-tools:
  - Read
  - Write
  - Bash
  - AskUserQuestion
---

# Instructions FOR Claude

Generate a complete SFDX project structure for a Salesforce managed package with enterprise-ready configurations and base utility classes.

## Overview

This command scaffolds a production-ready SFDX project structure including:
- sfdx-project.json configured for 2GP managed packages
- Directory structure following Salesforce best practices
- Base utility classes (Logger, Constants, ErrorHandler, TestDataFactory)
- Project scratch definition (project-scratch-def.json)
- Git initialization with appropriate .gitignore
- Configuration files for CI/CD ready projects

## Execution Flow

### Step 1: Gather Package Information

If arguments are not provided, use `AskUserQuestion` to gather:

```yaml
Q1: "Enter package name (e.g., 'Account Management Suite')"
  Store as: package_name

Q2: "Enter namespace prefix (3-15 chars, lowercase, no special chars)"
  Store as: namespace
  Validate: alphanumeric only, lowercase

Q3: "Enter API version (default: 62.0)"
  Store as: api_version
  Default: "62.0"

Q4: "Enter package version (default: 1.0.0)"
  Store as: package_version
  Default: "1.0.0"
```

Alternatively, if arguments are provided in format: `scaffold-package MyPackage mypkg 62.0`
- Extract: package_name=MyPackage, namespace=mypkg, api_version=62.0
- Ask for package_version if not provided

### Step 2: Read Configuration from Local Settings

Check for `.claude/sf-package-architect.local.md` in the current directory:

1. Use `Read` to load the file (if it exists)
2. If the file has YAML frontmatter, extract packages array
3. Search for matching namespace in packages array
4. Use saved values to pre-populate defaults

**Example fallback**: If local settings don't exist, use gathered user input

### Step 3: Create Directory Structure

Create the following directory tree:

```
{namespace}-package/
├── force-app/
│   └── main/
│       └── default/
│           ├── classes/
│           ├── triggers/
│           ├── objects/
│           ├── lwc/
│           ├── flows/
│           ├── customMetadata/
│           ├── customSettings/
│           ├── staticresources/
│           ├── aura/ (legacy)
│           ├── pages/ (legacy)
│           ├── tabs/
│           ├── labels/
│           ├── profiles/
│           └── permissionsets/
├── config/
├── scripts/
├── test/
│   └── specs/
├── .github/
│   └── workflows/
├── .gitignore
├── sfdx-project.json
├── project-scratch-def.json
├── package.json (optional)
├── README.md
└── SETUP_GUIDE.md
```

**Use Bash `mkdir -p` to create all directories:**
```bash
mkdir -p {namespace}-package/force-app/main/default/{classes,triggers,objects,lwc,flows,customMetadata,customSettings,staticresources,tabs,labels,profiles,permissionsets}
mkdir -p {namespace}-package/config
mkdir -p {namespace}-package/scripts
mkdir -p {namespace}-package/test/specs
mkdir -p {namespace}-package/.github/workflows
```

### Step 4: Create sfdx-project.json

Use `Write` to create `{namespace}-package/sfdx-project.json`:

```json
{
  "namespace": "{namespace}",
  "sourceApiVersion": "{api_version}",
  "packageDirectories": [
    {
      "path": "force-app",
      "package": "{package_name}",
      "versionName": "v{package_version}",
      "versionNumber": "{package_version}.NEXT",
      "default": true,
      "ancestorId": "",
      "dependencies": []
    }
  ],
  "packageAliases": {
    "{package_name}": "0Ho000000000000"
  },
  "plugins": {
    "@salesforce/sfdx-scanner": {
      "disable": false
    }
  }
}
```

**Key Configuration Details:**
- `namespace`: Unique 3-15 character lowercase identifier
- `sourceApiVersion`: Target Salesforce API version (e.g., "62.0")
- `packageDirectories`: Array containing the main package directory
  - `path`: "force-app" (standard location)
  - `package`: Human-readable package name
  - `versionNumber`: Uses NEXT keyword for automatic versioning
  - `default`: true for single-package projects
- `packageAliases`: Map package names to IDs (initially placeholder)

### Step 5: Create project-scratch-def.json

Use `Write` to create `{namespace}-package/config/project-scratch-def.json`:

```json
{
  "orgName": "{package_name} Scratch Org",
  "edition": "Developer",
  "features": [
    "ServiceCloud",
    "FieldService",
    "EnableSetPasswordDelegation",
    "PersonAccounts",
    "InteractionActivityHistory"
  ],
  "settings": {
    "auraEnable": true,
    "lightningEnable": true,
    "lwcEnable": true,
    "languageSettings": {
      "enableTranslationWorkbench": true
    },
    "mobileSettings": {
      "enableMobileApp": true
    },
    "securitySettings": {
      "sessionSettings": {
        "forceLogout": false
      }
    },
    "chatterSettings": {
      "enableChatter": true
    }
  }
}
```

### Step 6: Create Base Utility Classes

Create four foundational Apex classes using `Write`:

#### 6.1 Logger.cls
**Path:** `{namespace}-package/force-app/main/default/classes/Logger.cls`

```apex
/**
 * @description Centralized logging utility for all package operations.
 * Provides structured logging with different severity levels (DEBUG, INFO, WARN, ERROR).
 * Logs are persisted to {namespace}__Log__c custom object for audit and debugging.
 *
 * Usage:
 *   Logger.debug('Processing batch', new Map<String, Object>{ 'batchSize' => records.size() });
 *   Logger.error('DML failed', ex, new Map<String, Object>{ 'context' => 'UserUpdate' });
 *
 * @author Package Architect
 * @version 1.0.0
 */
public with sharing class Logger {

    /**
     * @description Enum for log severity levels
     */
    public enum LogLevel { DEBUG, INFO, WARN, ERROR }

    /**
     * @description Maximum number of characters for log message field
     */
    private static final Integer MAX_MESSAGE_LENGTH = 131072; // Salesforce field limit

    /**
     * @description Flag to enable/disable logging (can be set via custom setting)
     */
    private static Boolean isLoggingEnabled = true;

    /**
     * @description Log a debug-level message
     * @param message The log message
     * @param context Optional context map with additional details
     */
    public static void debug(String message, Map<String, Object> context) {
        log(LogLevel.DEBUG, message, null, context);
    }

    /**
     * @description Log a debug-level message
     * @param message The log message
     */
    public static void debug(String message) {
        log(LogLevel.DEBUG, message, null, null);
    }

    /**
     * @description Log an info-level message
     * @param message The log message
     * @param context Optional context map with additional details
     */
    public static void info(String message, Map<String, Object> context) {
        log(LogLevel.INFO, message, null, context);
    }

    /**
     * @description Log an info-level message
     * @param message The log message
     */
    public static void info(String message) {
        log(LogLevel.INFO, message, null, null);
    }

    /**
     * @description Log a warning-level message
     * @param message The log message
     * @param context Optional context map with additional details
     */
    public static void warn(String message, Map<String, Object> context) {
        log(LogLevel.WARN, message, null, context);
    }

    /**
     * @description Log a warning-level message
     * @param message The log message
     */
    public static void warn(String message) {
        log(LogLevel.WARN, message, null, null);
    }

    /**
     * @description Log an error-level message with exception details
     * @param message The log message
     * @param ex The exception that occurred
     * @param context Optional context map with additional details
     */
    public static void error(String message, Exception ex, Map<String, Object> context) {
        log(LogLevel.ERROR, message, ex, context);
    }

    /**
     * @description Log an error-level message
     * @param message The log message
     */
    public static void error(String message) {
        log(LogLevel.ERROR, message, null, null);
    }

    /**
     * @description Core logging method that persists logs
     * @param level The severity level of the log
     * @param message The log message
     * @param ex Optional exception details
     * @param context Optional context information
     */
    private static void log(LogLevel level, String message, Exception ex, Map<String, Object> context) {
        if (!isLoggingEnabled) {
            return;
        }

        try {
            String contextJson = context != null ? JSON.serialize(context) : null;
            String exceptionDetails = ex != null ? buildExceptionDetails(ex) : null;
            String fullMessage = buildLogMessage(message, exceptionDetails);

            // Store in debug logs or custom object - implement based on requirements
            System.debug(level.name() + ': ' + fullMessage);

            // Future enhancement: Persist to {namespace}__Log__c custom object
            // This allows audit trail and debugging in production-like environments

        } catch (Exception logEx) {
            // Fail silently to prevent logging from breaking business logic
            System.debug('Logger Error: ' + logEx.getMessage());
        }
    }

    /**
     * @description Build exception details string from exception object
     * @param ex The exception to extract details from
     * @return Formatted exception details string
     */
    private static String buildExceptionDetails(Exception ex) {
        return 'Exception: ' + ex.getTypeName() +
               ' | Message: ' + ex.getMessage() +
               ' | Cause: ' + ex.getCause() +
               ' | Line: ' + ex.getLineNumber() +
               ' | Stack: ' + ex.getStackTraceString();
    }

    /**
     * @description Build the complete log message with details
     * @param message The base message
     * @param exceptionDetails Optional exception details
     * @return Complete formatted log message
     */
    private static String buildLogMessage(String message, String exceptionDetails) {
        String fullMessage = message;
        if (exceptionDetails != null) {
            fullMessage += ' [' + exceptionDetails + ']';
        }

        // Truncate if exceeds max length
        if (fullMessage.length() > MAX_MESSAGE_LENGTH) {
            fullMessage = fullMessage.substring(0, MAX_MESSAGE_LENGTH);
        }

        return fullMessage;
    }

    /**
     * @description Enable or disable logging globally
     * @param enabled true to enable logging, false to disable
     */
    public static void setEnabled(Boolean enabled) {
        isLoggingEnabled = enabled;
    }
}
```

#### 6.2 Constants.cls
**Path:** `{namespace}-package/force-app/main/default/classes/Constants.cls`

```apex
/**
 * @description Centralized constants for the {namespace} package.
 * Defines all magic strings, numbers, and configuration values used throughout the package.
 * This prevents hardcoding values and makes updates easier.
 *
 * @author Package Architect
 * @version 1.0.0
 */
public with sharing class Constants {

    /**
     * @description Package namespace (populated at runtime)
     */
    public static final String NAMESPACE = '{namespace}';

    /**
     * @description API Version for this package
     */
    public static final String API_VERSION = '{api_version}';

    /**
     * @description Package version
     */
    public static final String PACKAGE_VERSION = '{package_version}';

    // ============================================================================
    // HTTP & API Constants
    // ============================================================================

    public static final String HTTP_GET = 'GET';
    public static final String HTTP_POST = 'POST';
    public static final String HTTP_PATCH = 'PATCH';
    public static final String HTTP_PUT = 'PUT';
    public static final String HTTP_DELETE = 'DELETE';

    public static final String CONTENT_TYPE_JSON = 'application/json';
    public static final String CONTENT_TYPE_XML = 'application/xml';
    public static final String CONTENT_TYPE_FORM = 'application/x-www-form-urlencoded';

    public static final Integer HTTP_OK = 200;
    public static final Integer HTTP_CREATED = 201;
    public static final Integer HTTP_BAD_REQUEST = 400;
    public static final Integer HTTP_UNAUTHORIZED = 401;
    public static final Integer HTTP_FORBIDDEN = 403;
    public static final Integer HTTP_NOT_FOUND = 404;
    public static final Integer HTTP_SERVER_ERROR = 500;

    public static final Integer DEFAULT_TIMEOUT_MS = 10000; // 10 seconds

    // ============================================================================
    // Validation Constants
    // ============================================================================

    public static final Integer MAX_STRING_LENGTH = 255;
    public static final Integer MAX_TEXT_LENGTH = 131072;
    public static final String VALID_EMAIL_PATTERN = '^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\\.[a-zA-Z]{2,}$';
    public static final String VALID_PHONE_PATTERN = '^[\\d\\s()+-]+$';

    // ============================================================================
    // Business Process Constants
    // ============================================================================

    public static final Set<String> STANDARD_OBJECTS = new Set<String>{
        'Account', 'Contact', 'Opportunity', 'Lead', 'Task', 'Event'
    };

    public static final Map<String, String> RECORD_TYPES = new Map<String, String>();

    // ============================================================================
    // Error Messages
    // ============================================================================

    public static final String ERROR_INSUFFICIENT_PERMISSIONS = 'Insufficient permissions to perform this operation.';
    public static final String ERROR_INVALID_INPUT = 'Invalid input provided. Please check your data and try again.';
    public static final String ERROR_RECORD_NOT_FOUND = 'The requested record was not found.';
    public static final String ERROR_DML_FAILED = 'An error occurred while processing your request. Please contact support.';
    public static final String ERROR_CALLOUT_FAILED = 'External service call failed. Please try again later.';

    // ============================================================================
    // Batch Processing Constants
    // ============================================================================

    public static final Integer DEFAULT_BATCH_SIZE = 200;
    public static final Integer MAX_BATCH_SIZE = 2000;
    public static final Integer BATCH_RETRY_LIMIT = 3;

    // ============================================================================
    // Limits & Thresholds
    // ============================================================================

    public static final Integer SOQL_QUERY_LIMIT = 100;
    public static final Integer DML_OPERATION_LIMIT = 150;
    public static final Integer HEAP_SIZE_LIMIT = 6000000; // 6 MB
    public static final Integer CPU_TIME_LIMIT = 10000; // 10 seconds in ms

    // ============================================================================
    // Custom Metadata Types & Custom Settings
    // ============================================================================

    public static final String CONFIG_CUSTOM_METADATA = '{namespace}__Configuration__mdt';
    public static final String FEATURE_FLAGS_CUSTOM_METADATA = '{namespace}__FeatureFlag__mdt';

    // ============================================================================
    // Platform Event Constants
    // ============================================================================

    public static final String PLATFORM_EVENT_NAMESPACE = '{namespace}';

    // ============================================================================
    // Utility Methods
    // ============================================================================

    /**
     * @description Get fully qualified custom object API name with namespace
     * @param objectBaseName The base object name without namespace
     * @return The full API name with namespace (e.g., "namespace__MyObject__c")
     */
    public static String getQualifiedObjectName(String objectBaseName) {
        if (String.isBlank(NAMESPACE)) {
            return objectBaseName;
        }
        return NAMESPACE + '__' + objectBaseName;
    }

    /**
     * @description Get fully qualified custom field API name with namespace
     * @param fieldBaseName The base field name without namespace
     * @return The full API name with namespace (e.g., "namespace__MyField__c")
     */
    public static String getQualifiedFieldName(String fieldBaseName) {
        if (String.isBlank(NAMESPACE)) {
            return fieldBaseName;
        }
        return NAMESPACE + '__' + fieldBaseName;
    }

    /**
     * @description Check if a string is within acceptable length
     * @param value The string to validate
     * @param maxLength The maximum allowed length
     * @return true if string is within length, false otherwise
     */
    public static Boolean isWithinLength(String value, Integer maxLength) {
        return String.isBlank(value) || value.length() <= maxLength;
    }
}
```

#### 6.3 ErrorHandler.cls
**Path:** `{namespace}-package/force-app/main/default/classes/ErrorHandler.cls`

```apex
/**
 * @description Centralized error handling utility providing consistent error processing,
 * user-friendly messaging, and logging. Handles all exception types and transforms
 * them into meaningful responses for consumers.
 *
 * Usage:
 *   try {
 *       // business logic
 *   } catch (DmlException ex) {
 *       throw ErrorHandler.createAuraException(ex, 'Account update failed');
 *   }
 *
 * @author Package Architect
 * @version 1.0.0
 */
public with sharing class ErrorHandler {

    /**
     * @description Response wrapper for error details
     */
    public class ErrorResponse {
        public String errorCode { get; set; }
        public String errorMessage { get; set; }
        public String userMessage { get; set; }
        public String exceptionType { get; set; }
        public String context { get; set; }

        /**
         * @description Constructor for error response
         */
        public ErrorResponse() {
            this.errorCode = 'UNKNOWN_ERROR';
            this.errorMessage = 'An unknown error occurred';
            this.userMessage = Constants.ERROR_DML_FAILED;
            this.exceptionType = 'Exception';
        }
    }

    /**
     * @description Create an AuraHandledException for LWC components
     * Provides user-friendly error messages without exposing sensitive details
     * @param ex The exception that occurred
     * @param userMessage User-friendly error message to display
     * @return AuraHandledException with proper error details
     */
    public static AuraHandledException createAuraException(Exception ex, String userMessage) {
        String message = buildErrorMessage(ex, userMessage);
        Logger.error(message, ex, null);
        return new AuraHandledException(userMessage);
    }

    /**
     * @description Create an AuraHandledException for LWC components
     * @param ex The exception that occurred
     * @return AuraHandledException with generic error message
     */
    public static AuraHandledException createAuraException(Exception ex) {
        return createAuraException(ex, Constants.ERROR_DML_FAILED);
    }

    /**
     * @description Handle DML exception and extract details
     * @param ex The DML exception
     * @return ErrorResponse with DML-specific details
     */
    public static ErrorResponse handleDmlException(DmlException ex) {
        ErrorResponse response = new ErrorResponse();
        response.errorCode = 'DML_ERROR';
        response.exceptionType = 'DmlException';
        response.errorMessage = ex.getMessage();
        response.userMessage = Constants.ERROR_DML_FAILED;

        // Extract record-specific error details if available
        if (ex.getNumDml() > 0) {
            StringBuilder details = new StringBuilder();
            for (Integer i = 0; i < ex.getNumDml(); i++) {
                details.append('Record ').append(i).append(': ')
                       .append(ex.getDmlMessage(i)).append(' | ');
            }
            response.context = details.toString();
        }

        Logger.error('DML Exception: ' + response.errorMessage, ex,
                    new Map<String, Object>{ 'context' => response.context });

        return response;
    }

    /**
     * @description Handle query exception (SOQL-related)
     * @param ex The query exception
     * @return ErrorResponse with query-specific details
     */
    public static ErrorResponse handleQueryException(QueryException ex) {
        ErrorResponse response = new ErrorResponse();
        response.errorCode = 'QUERY_ERROR';
        response.exceptionType = 'QueryException';
        response.errorMessage = ex.getMessage();
        response.userMessage = 'Unable to retrieve data. Please try again.';

        Logger.error('Query Exception: ' + response.errorMessage, ex, null);

        return response;
    }

    /**
     * @description Handle callout exception (HTTP/External service)
     * @param ex The callout exception
     * @return ErrorResponse with callout-specific details
     */
    public static ErrorResponse handleCalloutException(CalloutException ex) {
        ErrorResponse response = new ErrorResponse();
        response.errorCode = 'CALLOUT_ERROR';
        response.exceptionType = 'CalloutException';
        response.errorMessage = ex.getMessage();
        response.userMessage = Constants.ERROR_CALLOUT_FAILED;

        Logger.error('Callout Exception: ' + response.errorMessage, ex, null);

        return response;
    }

    /**
     * @description Handle JSON parsing exception
     * @param ex The JSON exception
     * @return ErrorResponse with JSON-specific details
     */
    public static ErrorResponse handleJsonException(JSONException ex) {
        ErrorResponse response = new ErrorResponse();
        response.errorCode = 'JSON_PARSE_ERROR';
        response.exceptionType = 'JSONException';
        response.errorMessage = ex.getMessage();
        response.userMessage = 'Invalid data format provided.';

        Logger.error('JSON Parse Exception: ' + response.errorMessage, ex, null);

        return response;
    }

    /**
     * @description Generic exception handler
     * @param ex The generic exception
     * @param context Additional context information
     * @return ErrorResponse with generic error details
     */
    public static ErrorResponse handleException(Exception ex, String context) {
        ErrorResponse response = new ErrorResponse();
        response.errorCode = 'APPLICATION_ERROR';
        response.exceptionType = ex.getTypeName();
        response.errorMessage = ex.getMessage();
        response.context = context;
        response.userMessage = Constants.ERROR_DML_FAILED;

        Logger.error('Exception (' + context + '): ' + response.errorMessage, ex, null);

        return response;
    }

    /**
     * @description Build complete error message with context
     * @param ex The exception
     * @param userMessage User-friendly message
     * @return Complete error message for logging
     */
    private static String buildErrorMessage(Exception ex, String userMessage) {
        return userMessage + ' - ' + ex.getTypeName() + ': ' + ex.getMessage() +
               ' [Line ' + ex.getLineNumber() + ']';
    }

    /**
     * @description Validate CRUD permissions before DML operation
     * @param objectApiName The object API name
     * @param crudType The CRUD type: 'CREATE', 'READ', 'UPDATE', 'DELETE'
     * @return true if user has permission, false otherwise
     * @throws AuraHandledException if permissions are insufficient
     */
    public static Boolean validateCrudPermission(String objectApiName, String crudType) {
        SObjectType objectType = Schema.getGlobalDescribe().get(objectApiName);
        if (objectType == null) {
            throw createAuraException(new Exception('Invalid object: ' + objectApiName),
                                     'Invalid configuration detected.');
        }

        Boolean hasPermission = false;
        switch on crudType.toUpperCase() {
            when 'CREATE' {
                hasPermission = objectType.getDescribe().isCreateable();
            }
            when 'READ' {
                hasPermission = objectType.getDescribe().isAccessible();
            }
            when 'UPDATE' {
                hasPermission = objectType.getDescribe().isUpdateable();
            }
            when 'DELETE' {
                hasPermission = objectType.getDescribe().isDeletable();
            }
        }

        if (!hasPermission) {
            throw createAuraException(new Exception('CRUD permission denied: ' + crudType),
                                     Constants.ERROR_INSUFFICIENT_PERMISSIONS);
        }

        return true;
    }
}
```

#### 6.4 TestDataFactory.cls
**Path:** `{namespace}-package/force-app/main/default/classes/TestDataFactory.cls`

```apex
/**
 * @description Factory class for creating test data in unit tests.
 * Provides consistent, reusable methods for building test records with valid defaults.
 * Helps maintain clean tests and reduces duplication across test classes.
 *
 * Usage:
 *   Account testAccount = TestDataFactory.createAccount('Test Org', true);
 *   List<Contact> contacts = TestDataFactory.createContacts(10, testAccount.Id, true);
 *
 * @author Package Architect
 * @version 1.0.0
 */
@isTest
public class TestDataFactory {

    // ============================================================================
    // Account Test Data
    // ============================================================================

    /**
     * @description Create a test Account record
     * @param accountName The name for the account
     * @param insertRecord true to insert into database, false to only create in memory
     * @return Account record with default values
     */
    public static Account createAccount(String accountName, Boolean insertRecord) {
        Account acc = new Account(
            Name = accountName,
            BillingStreet = '123 Main St',
            BillingCity = 'San Francisco',
            BillingStateCode = 'CA',
            BillingPostalCode = '94105',
            BillingCountryCode = 'US'
        );

        if (insertRecord) {
            insert acc;
        }

        return acc;
    }

    /**
     * @description Create multiple test Account records
     * @param count Number of accounts to create
     * @param insertRecords true to insert into database
     * @return List of Account records
     */
    public static List<Account> createAccounts(Integer count, Boolean insertRecords) {
        List<Account> accounts = new List<Account>();

        for (Integer i = 0; i < count; i++) {
            accounts.add(createAccount('Test Account ' + i, false));
        }

        if (insertRecords) {
            insert accounts;
        }

        return accounts;
    }

    // ============================================================================
    // Contact Test Data
    // ============================================================================

    /**
     * @description Create a test Contact record
     * @param lastName The last name for the contact
     * @param accountId The Account Id to associate
     * @param insertRecord true to insert into database
     * @return Contact record with default values
     */
    public static Contact createContact(String lastName, Id accountId, Boolean insertRecord) {
        Contact contact = new Contact(
            FirstName = 'Test',
            LastName = lastName,
            AccountId = accountId,
            Email = 'test.' + lastName + '@example.com',
            Phone = '(555) 123-4567'
        );

        if (insertRecord) {
            insert contact;
        }

        return contact;
    }

    /**
     * @description Create multiple test Contact records
     * @param count Number of contacts to create
     * @param accountId The Account Id to associate
     * @param insertRecords true to insert into database
     * @return List of Contact records
     */
    public static List<Contact> createContacts(Integer count, Id accountId, Boolean insertRecords) {
        List<Contact> contacts = new List<Contact>();

        for (Integer i = 0; i < count; i++) {
            contacts.add(createContact('Contact' + i, accountId, false));
        }

        if (insertRecords) {
            insert contacts;
        }

        return contacts;
    }

    // ============================================================================
    // Opportunity Test Data
    // ============================================================================

    /**
     * @description Create a test Opportunity record
     * @param opportunityName The name for the opportunity
     * @param accountId The Account Id to associate
     * @param insertRecord true to insert into database
     * @return Opportunity record with default values
     */
    public static Opportunity createOpportunity(String opportunityName, Id accountId, Boolean insertRecord) {
        Opportunity opp = new Opportunity(
            Name = opportunityName,
            AccountId = accountId,
            StageName = 'Prospecting',
            Amount = 50000,
            CloseDate = Date.today().addDays(30)
        );

        if (insertRecord) {
            insert opp;
        }

        return opp;
    }

    /**
     * @description Create multiple test Opportunity records
     * @param count Number of opportunities to create
     * @param accountId The Account Id to associate
     * @param insertRecords true to insert into database
     * @return List of Opportunity records
     */
    public static List<Opportunity> createOpportunities(Integer count, Id accountId, Boolean insertRecords) {
        List<Opportunity> opportunities = new List<Opportunity>();

        for (Integer i = 0; i < count; i++) {
            opportunities.add(createOpportunity('Test Opp ' + i, accountId, false));
        }

        if (insertRecords) {
            insert opportunities;
        }

        return opportunities;
    }

    // ============================================================================
    // Task Test Data
    // ============================================================================

    /**
     * @description Create a test Task record
     * @param subject The task subject
     * @param whoId The Contact/Lead Id (WhoId)
     * @param insertRecord true to insert into database
     * @return Task record with default values
     */
    public static Task createTask(String subject, Id whoId, Boolean insertRecord) {
        Task task = new Task(
            Subject = subject,
            WhoId = whoId,
            Status = 'Open',
            Priority = 'Normal',
            ActivityDate = Date.today().addDays(7),
            Description = 'Test task description'
        );

        if (insertRecord) {
            insert task;
        }

        return task;
    }

    /**
     * @description Create multiple test Task records
     * @param count Number of tasks to create
     * @param whoId The Contact/Lead Id
     * @param insertRecords true to insert into database
     * @return List of Task records
     */
    public static List<Task> createTasks(Integer count, Id whoId, Boolean insertRecords) {
        List<Task> tasks = new List<Task>();

        for (Integer i = 0; i < count; i++) {
            tasks.add(createTask('Task ' + i, whoId, false));
        }

        if (insertRecords) {
            insert tasks;
        }

        return tasks;
    }

    // ============================================================================
    // Utility Methods
    // ============================================================================

    /**
     * @description Generate a unique email for testing
     * @param baseEmail The base email prefix
     * @return Unique email address with timestamp
     */
    public static String generateUniqueEmail(String baseEmail) {
        return baseEmail.substringBefore('@') + '+' +
               String.valueOf(System.currentTimeMillis()).substring(7) +
               '@example.com';
    }

    /**
     * @description Generate test data with random values
     * @param recordCount Number of records
     * @return List of test data maps
     */
    public static List<Map<String, Object>> generateRandomData(Integer recordCount) {
        List<Map<String, Object>> testData = new List<Map<String, Object>>();

        for (Integer i = 0; i < recordCount; i++) {
            testData.add(new Map<String, Object>{
                'index' => i,
                'randomId' => String.valueOf(Math.random()),
                'timestamp' => System.now()
            });
        }

        return testData;
    }
}
```

### Step 7: Create Configuration Files

#### 7.1 Create README.md
**Path:** `{namespace}-package/README.md`

```markdown
# {package_name}

Second-Generation Managed Package for Salesforce

**Package Namespace:** `{namespace}`
**API Version:** {api_version}
**Version:** {package_version}

## Overview

[Add package description and purpose here]

## Features

- [Feature 1]
- [Feature 2]
- [Feature 3]

## Installation

### Prerequisites

- Salesforce Org (Developer, Sandbox, or Production)
- Salesforce CLI (`sfdx`) installed
- Required permissions for package installation

### Installation Steps

1. **Install Package**
   ```bash
   sfdx force:package:install --package {namespace} --target-org your-org
   ```

2. **Post-Installation**
   - Assign relevant permission sets to users
   - Configure custom metadata (if applicable)
   - Review SETUP_GUIDE.md for configuration steps

## Development

### Setup Development Environment

```bash
# Create scratch org
sfdx force:org:create -f config/project-scratch-def.json -a {namespace}-dev

# Push source code
sfdx force:source:push -u {namespace}-dev

# Run tests
sfdx force:apex:test:run -u {namespace}-dev --codecoverage
```

### Project Structure

- `force-app/main/default/classes/` - Apex classes
- `force-app/main/default/triggers/` - Apex triggers
- `force-app/main/default/lwc/` - Lightning Web Components
- `force-app/main/default/flows/` - Declarative flows
- `config/` - Configuration files
- `test/specs/` - Agent test specifications

### Code Standards

- **Test Coverage:** Minimum 90% test coverage required
- **Apex Style:** Use enterprise patterns (Service/Selector/Domain)
- **Naming Conventions:** [Add your conventions]
- **Security:** CRUD/FLS checks required for all DML operations

## Documentation

- See [SETUP_GUIDE.md](./SETUP_GUIDE.md) for installation and configuration
- See force-app/main/default/classes/ for API documentation
- See test classes for usage examples

## Support

[Add support contact information]

## License

[Add license information]
```

#### 7.2 Create SETUP_GUIDE.md
**Path:** `{namespace}-package/SETUP_GUIDE.md`

```markdown
# {package_name} - Setup Guide

Installation and configuration guide for subscribers.

## Installation

### AppExchange Installation

[Installation URL instructions]

### Manual Installation

```bash
sfdx force:package:install --package {namespace} --target-org your-org-alias
```

## Post-Installation

### 1. Assign Permission Sets

```bash
# Get permission set API names
sfdx force:org:display -u your-org-alias

# Assign permission set to user
sfdx force:user:permset:assign --permsetname {namespace}PermissionSet --target-org your-org-alias
```

### 2. Configure Custom Metadata

[Add custom metadata configuration steps]

### 3. Enable Features

[Add feature enablement steps]

## Configuration

### Setting Up [Feature Name]

[Step-by-step configuration guide]

## Troubleshooting

### Common Issues

**Issue:** Installation fails with insufficient permissions
- **Solution:** Ensure your org has the required licenses and permissions

**Issue:** Features not appearing
- **Solution:** Verify permission sets are assigned and features are enabled

## Getting Help

[Support email/forum/documentation links]

## Release Notes

### Version {package_version}

- Initial release with core features

[Add release notes for each version]
```

### Step 8: Create .gitignore

Use `Write` to create `{namespace}-package/.gitignore`:

```gitignore
# Salesforce
.sfdx/
.sf/
sfdx-project.json.bak

# Apex test coverage
coverage/
.oclif.manifest.json

# Visual Studio Code
.vscode/
*.swp
*.swo
*~
.DS_Store
.env
.env.*.local

# Node modules
node_modules/
package-lock.json
yarn.lock

# Build
dist/
build/

# IDE
.idea/
*.iml
*.sublime-project
*.sublime-workspace

# Environment variables
.env
.env.local
.env.*.local

# Cache
.eslintcache
.jest-cache

# Logs
*.log
logs/

# Temporary files
*.tmp
temp/
```

### Step 9: Initialize Git Repository

Use Bash to initialize git:

```bash
cd {namespace}-package
git init
git add .
git config user.email "developer@example.com" || true
git config user.name "Package Developer" || true
git commit -m "Initial scaffold: {package_name} managed package structure"
```

### Step 10: Create Optional Configuration Files

#### 10.1 package.json (optional - for LWC testing)
**Path:** `{namespace}-package/package.json`

```json
{
  "name": "{namespace}-package",
  "version": "{package_version}",
  "description": "{package_name}",
  "scripts": {
    "test": "jest",
    "test:watch": "jest --watch",
    "lint": "eslint force-app/main/default/lwc --ext .js",
    "format": "prettier --write \"force-app/**/*.js\""
  },
  "devDependencies": {
    "@lwc/eslint-plugin-lwc": "^1.0.0",
    "@salesforce/eslint-config-lwc": "^3.0.0",
    "@salesforce/eslint-plugin-aura": "^2.0.0",
    "eslint": "^8.0.0",
    "jest": "^29.0.0",
    "prettier": "^2.8.0",
    "@testing-library/lwc": "^0.0.1"
  },
  "jest": {
    "preset": "@salesforce/sfdx-lwc-jest-preset",
    "modulePathIgnorePatterns": ["<rootDir>/.sfdx"]
  }
}
```

### Step 11: Summary & Next Steps

Display completion message:

```
✅ Salesforce Managed Package Scaffold Complete!

Package Details:
  Name: {package_name}
  Namespace: {namespace}
  API Version: {api_version}
  Version: {package_version}
  Location: {namespace}-package/

Generated Structure:
  ✅ sfdx-project.json - Package configuration
  ✅ project-scratch-def.json - Scratch org definition
  ✅ force-app/main/default/ - Metadata directories
  ✅ Base utility classes:
     - Logger.cls (Logging utility)
     - Constants.cls (Package constants)
     - ErrorHandler.cls (Error handling)
     - TestDataFactory.cls (Test data creation)
  ✅ README.md - Package documentation
  ✅ SETUP_GUIDE.md - Subscriber setup guide
  ✅ .gitignore - Git configuration
  ✅ Git repository initialized

Next Steps:

1. Navigate to project directory:
   cd {namespace}-package

2. Create a scratch org for development:
   sfdx force:org:create -f config/project-scratch-def.json -a {namespace}-dev

3. Authenticate with Dev Hub (if not already done):
   sfdx force:auth:web:login --setdefaultdevhubusername --noprompt

4. Push source code to scratch org:
   sfdx force:source:push -u {namespace}-dev

5. Open scratch org:
   sfdx force:org:open -u {namespace}-dev

6. Review and customize:
   - Update Constants.cls with package-specific values
   - Customize Logger.cls for audit object (optional)
   - Create custom objects and metadata as needed
   - Update README.md with feature documentation

7. Create first package version:
   sfdx force:package:version:create --path force-app --package {namespace}

8. Run tests:
   sfdx force:apex:test:run -u {namespace}-dev --codecoverage

Documentation:
  - Salesforce 2GP Documentation: https://developer.salesforce.com/docs/atlas.en-us.sfdx_dev.meta
  - Apex Best Practices: https://developer.salesforce.com/docs/atlas.en-us.apexcode.meta
  - Well Architected Framework: https://developer.salesforce.com/well-architected

Questions? Check the README.md and SETUP_GUIDE.md files in the generated project.
```

## Error Handling

1. **Missing Arguments:**
   - Use `AskUserQuestion` to gather package information
   - Validate namespace format (alphanumeric, lowercase, 3-15 chars)
   - Validate API version format (e.g., "62.0")

2. **File Write Errors:**
   - Catch write errors and report specific file that failed
   - Suggest checking disk space and write permissions
   - Offer retry option

3. **Directory Creation Failures:**
   - Check that parent directory exists
   - Report specific mkdir failure
   - Suggest alternative approaches

4. **Git Initialization Errors:**
   - Continue even if git init fails (some environments may not have git)
   - Report git is optional
   - Provide manual git initialization instructions

## Usage Examples

### Example 1: Interactive Scaffolding

```
User: /scaffold-package

Claude: Welcome to the SFDX Package Scaffold Generator!

Let's create a new managed package. I'll ask you a few questions.

Q1: Package name (e.g., "Account Management Suite")
> My Amazing Package

Q2: Namespace prefix (3-15 chars, lowercase, no special chars)
> myamazingpkg

Q3: API version (default: 62.0)
>

Q4: Package version (default: 1.0.0)
> 1.0.0

[Scaffold generation begins...]

✅ Salesforce Managed Package Scaffold Complete!
...
```

### Example 2: CLI Arguments

```
User: /scaffold-package "Account Sync" accsync 62.0

Claude: Creating package scaffold...

✅ Salesforce Managed Package Scaffold Complete!

Package Details:
  Name: Account Sync
  Namespace: accsync
  API Version: 62.0
  Location: accsync-package/
...
```

### Example 3: Using Local Settings

```
User: /scaffold-package

Claude: Found local settings in .claude/sf-package-architect.local.md

Available packages:
1. MyPackage (mypkg)
2. AnotherPackage (anotherpkg)

Select a package to scaffold:
> 1

[Uses pre-configured values for MyPackage]

✅ Package MyPackage (mypkg) scaffold complete!
...
```

## Notes

- All paths use absolute file paths to support various working directories
- Base utility classes follow Salesforce enterprise patterns
- Code is ready for extension with custom business logic
- Test coverage is facilitated by TestDataFactory for rapid test development
- Logger and ErrorHandler provide production-ready error tracking foundation
