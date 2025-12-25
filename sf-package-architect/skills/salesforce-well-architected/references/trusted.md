# Trusted Pillar - Detailed Guidance

## Overview

The Trusted pillar ensures your managed package is secure, reliable, and compliant. This reference provides comprehensive patterns and practices for implementing security, data protection, and reliability in Salesforce managed packages.

## Security Patterns

### CRUD/FLS Enforcement

**Why It Matters:**
Managed packages must respect subscriber org's security model. Failure to check CRUD/FLS can expose data users shouldn't access or allow unauthorized modifications.

**Implementation Patterns:**

**Pattern 1: Using Security.stripInaccessible()**
```apex
// Before DML - Remove inaccessible fields
List<Account> accounts = [SELECT Id, Name, Industry FROM Account];
SObjectAccessDecision decision = Security.stripInaccessible(
    AccessType.READABLE,
    accounts
);
return decision.getRecords();
```

**Pattern 2: Schema Describe Checks**
```apex
public class AccountService {
    public static void createAccount(Account acc) {
        // Check object-level create permission
        if (!Schema.sObjectType.Account.isCreateable()) {
            throw new SecurityException('Insufficient permissions to create Account');
        }

        // Check field-level create permission
        Map<String, Schema.SObjectField> fieldMap =
            Schema.SObjectType.Account.fields.getMap();

        if (!fieldMap.get('Industry').getDescribe().isCreateable()) {
            acc.Industry = null; // Strip field if not createable
        }

        insert acc;
    }
}
```

**Pattern 3: fflib-style Security Enforcement**
```apex
public class AccountsSelector {
    public List<Account> selectById(Set<Id> ids) {
        if (!Schema.sObjectType.Account.isAccessible()) {
            throw new SecurityException('Insufficient permissions');
        }

        return [SELECT Id, Name, Industry
                FROM Account
                WHERE Id IN :ids
                WITH SECURITY_ENFORCED];
    }
}
```

**Best Practices:**
- Always use `WITH SECURITY_ENFORCED` in SOQL queries for managed packages
- Check both object-level and field-level permissions
- Provide meaningful error messages to users
- Document security assumptions in code comments
- Never use `without sharing` unless absolutely necessary (and document why)

### Sharing Mode Declaration

**The Three Modes:**

**with sharing (Enforce sharing rules):**
```apex
public with sharing class AccountController {
    // Respects sharing rules - users see only records they have access to
    public List<Account> getAccounts() {
        return [SELECT Id, Name FROM Account];
    }
}
```

**without sharing (Bypass sharing rules):**
```apex
public without sharing class SystemLevelOperations {
    // Use sparingly - only for system-level operations
    // Document why sharing bypass is necessary
    public void performAdminOperation() {
        // Example: Cleanup job that needs to see all records
    }
}
```

**inherited sharing (Context-dependent):**
```apex
public inherited sharing class UtilityClass {
    // Inherits sharing from caller
    // Safe default for utility classes
    public static String formatCurrency(Decimal amount) {
        return String.valueOf(amount);
    }
}
```

**Decision Matrix:**

| Use Case | Recommended Mode | Rationale |
|----------|------------------|-----------|
| Controllers (LWC, Aura) | `with sharing` | Users should see their data only |
| Service layer | `with sharing` | Business logic respects security |
| Selector layer | `with sharing` | Query results filtered by sharing |
| Batch jobs (user-facing) | `with sharing` | Process user-visible data only |
| Batch jobs (system admin) | `without sharing` | System cleanup, maintenance |
| Utility classes | `inherited sharing` | Context-dependent behavior |
| Trigger handlers | `inherited sharing` | Preserve trigger execution context |

### Input Validation

**Prevent Injection Attacks:**

**SOQL Injection Prevention:**
```apex
// ❌ VULNERABLE - Never concatenate user input
public List<Account> searchAccounts(String searchTerm) {
    String query = 'SELECT Id, Name FROM Account WHERE Name LIKE \'%' +
                   searchTerm + '%\'';
    return Database.query(query);
}

// ✅ SAFE - Use bind variables
public List<Account> searchAccounts(String searchTerm) {
    String searchPattern = '%' + String.escapeSingleQuotes(searchTerm) + '%';
    return [SELECT Id, Name FROM Account WHERE Name LIKE :searchPattern];
}
```

**XSS Prevention in LWC:**
```javascript
// ❌ VULNERABLE - innerHTML with user data
template.querySelector('.message').innerHTML = userInput;

// ✅ SAFE - textContent or sanitize
template.querySelector('.message').textContent = userInput;

// ✅ SAFE - Use lightning-formatted-text
<lightning-formatted-text value={userInput}></lightning-formatted-text>
```

**Validation Pattern:**
```apex
public class InputValidator {
    public static String validateAlphanumeric(String input, String fieldName) {
        if (String.isBlank(input)) {
            throw new ValidationException(fieldName + ' is required');
        }

        Pattern alphanumeric = Pattern.compile('^[a-zA-Z0-9]+$');
        if (!alphanumeric.matcher(input).matches()) {
            throw new ValidationException(fieldName + ' must be alphanumeric');
        }

        return input;
    }

    public static String validateEmail(String email) {
        if (String.isBlank(email)) {
            throw new ValidationException('Email is required');
        }

        Pattern emailPattern = Pattern.compile(
            '^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\\.[a-zA-Z]{2,}$'
        );
        if (!emailPattern.matcher(email).matches()) {
            throw new ValidationException('Invalid email format');
        }

        return email;
    }
}
```

### Data Encryption

**Platform Encryption:**
```apex
// Enable Platform Encryption for sensitive fields
// Configure in Setup > Platform Encryption > Encryption Policy

// Mark fields as encrypted in field definitions:
// - SSN__c (Deterministic encryption for exact match queries)
// - CreditCard__c (Probabilistic encryption for highest security)
```

**Custom Encryption (when Platform Encryption isn't available):**
```apex
public class EncryptionService {
    private static final String ALGORITHM = 'AES256';

    public static String encrypt(String data, String keyName) {
        Blob key = Crypto.generateAesKey(256);
        // Store key in Named Credential or Custom Metadata

        Blob dataBlob = Blob.valueOf(data);
        Blob encrypted = Crypto.encryptWithManagedIV(ALGORITHM, key, dataBlob);

        return EncodingUtil.base64Encode(encrypted);
    }

    public static String decrypt(String encryptedData, String keyName) {
        Blob key = retrieveKey(keyName); // From Named Credential
        Blob encryptedBlob = EncodingUtil.base64Decode(encryptedData);
        Blob decrypted = Crypto.decryptWithManagedIV(ALGORITHM, key, encryptedBlob);

        return decrypted.toString();
    }
}
```

## Reliability Patterns

### Error Handling

**Comprehensive Error Handling:**
```apex
public class AccountService {
    public static void processAccounts(List<Account> accounts) {
        Savepoint sp = Database.setSavepoint();

        try {
            // Validate inputs
            validateAccounts(accounts);

            // Business logic
            for (Account acc : accounts) {
                processAccount(acc);
            }

            // DML with partial success handling
            Database.SaveResult[] results = Database.insert(accounts, false);

            // Process results
            List<String> errors = new List<String>();
            for (Integer i = 0; i < results.size(); i++) {
                if (!results[i].isSuccess()) {
                    errors.add('Row ' + i + ': ' +
                              results[i].getErrors()[0].getMessage());
                }
            }

            if (!errors.isEmpty()) {
                throw new ProcessingException(String.join(errors, '\n'));
            }

        } catch (DmlException e) {
            Database.rollback(sp);
            // Log error
            logError('Account processing failed', e);
            // User-friendly message
            throw new AuraHandledException(
                'Failed to process accounts. Please contact support.'
            );
        } catch (Exception e) {
            Database.rollback(sp);
            logError('Unexpected error', e);
            throw new AuraHandledException('An unexpected error occurred');
        }
    }
}
```

**Custom Exception Classes:**
```apex
public class ValidationException extends Exception {}
public class SecurityException extends Exception {}
public class ProcessingException extends Exception {}
public class IntegrationException extends Exception {}
```

### Logging Without Exposing Sensitive Data

**Safe Logging Pattern:**
```apex
public class SecureLogger {
    public static void logError(String message, Exception e) {
        // Create log record (custom object or Platform Event)
        Error_Log__c log = new Error_Log__c();
        log.Message__c = sanitize(message);
        log.Stack_Trace__c = sanitize(e.getStackTraceString());
        log.Type__c = e.getTypeName();
        log.User__c = UserInfo.getUserId();
        log.Timestamp__c = System.now();

        // Never log:
        // - Credit card numbers
        // - SSNs
        // - Passwords
        // - API keys

        insert log;
    }

    private static String sanitize(String input) {
        if (String.isBlank(input)) return input;

        // Remove credit card patterns
        input = input.replaceAll('\\d{4}[- ]?\\d{4}[- ]?\\d{4}[- ]?\\d{4}',
                                 '****-****-****-****');
        // Remove SSN patterns
        input = input.replaceAll('\\d{3}-\\d{2}-\\d{4}', '***-**-****');
        // Remove email patterns (if sensitive)
        input = input.replaceAll('[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\\.[a-zA-Z]{2,}',
                                 '***@***.***');

        return input;
    }
}
```

## Testing Strategies

### Comprehensive Test Coverage

**Target: >90% Coverage with Meaningful Assertions**

**Test Data Factory:**
```apex
@isTest
public class TestDataFactory {
    public static Account createAccount(String name, Boolean doInsert) {
        Account acc = new Account(
            Name = name,
            Industry = 'Technology',
            BillingCity = 'San Francisco'
        );

        if (doInsert) {
            insert acc;
        }

        return acc;
    }

    public static List<Account> createAccounts(Integer count, Boolean doInsert) {
        List<Account> accounts = new List<Account>();
        for (Integer i = 0; i < count; i++) {
            accounts.add(createAccount('Test Account ' + i, false));
        }

        if (doInsert) {
            insert accounts;
        }

        return accounts;
    }
}
```

**Positive, Negative, and Edge Cases:**
```apex
@isTest
private class AccountServiceTest {

    @isTest
    static void testCreateAccount_Success() {
        // Positive case
        Account acc = new Account(Name = 'Test');

        Test.startTest();
        AccountService.createAccount(acc);
        Test.stopTest();

        Account result = [SELECT Id, Name FROM Account LIMIT 1];
        System.assertEquals('Test', result.Name, 'Account should be created');
    }

    @isTest
    static void testCreateAccount_InvalidData() {
        // Negative case - invalid data
        Account acc = new Account(); // Missing required Name

        Test.startTest();
        try {
            AccountService.createAccount(acc);
            System.assert(false, 'Should have thrown exception');
        } catch (DmlException e) {
            System.assert(true, 'Expected exception for invalid data');
        }
        Test.stopTest();
    }

    @isTest
    static void testCreateAccount_NoPermissions() {
        // Negative case - insufficient permissions
        User restrictedUser = createRestrictedUser();

        System.runAs(restrictedUser) {
            Account acc = new Account(Name = 'Test');

            Test.startTest();
            try {
                AccountService.createAccount(acc);
                System.assert(false, 'Should have thrown SecurityException');
            } catch (SecurityException e) {
                System.assert(e.getMessage().contains('permissions'),
                             'Should indicate permission error');
            }
            Test.stopTest();
        }
    }

    @isTest
    static void testBulkCreate_200Accounts() {
        // Edge case - bulk processing
        List<Account> accounts = TestDataFactory.createAccounts(200, false);

        Test.startTest();
        AccountService.bulkCreateAccounts(accounts);
        Test.stopTest();

        Integer count = [SELECT COUNT() FROM Account];
        System.assertEquals(200, count, 'All accounts should be created');
    }
}
```

### Security Testing

**Test CRUD/FLS Enforcement:**
```apex
@isTest
static void testSelector_EnforcesSecurity() {
    // Create restricted user without Account read access
    User restrictedUser = createRestrictedUser();

    // Create test data as admin
    Account acc = TestDataFactory.createAccount('Test', true);

    // Test as restricted user
    System.runAs(restrictedUser) {
        Test.startTest();
        try {
            AccountsSelector selector = new AccountsSelector();
            selector.selectById(new Set<Id>{ acc.Id });
            System.assert(false, 'Should throw SecurityException');
        } catch (SecurityException e) {
            System.assert(true, 'Security enforced correctly');
        }
        Test.stopTest();
    }
}
```

## Compliance

### GDPR Considerations

**Right to be Forgotten:**
```apex
public class DataPrivacyService {
    public static void erasePersonalData(Id personId) {
        // Anonymize or delete personal data
        Contact c = [SELECT Id, Email, Phone FROM Contact WHERE Id = :personId];

        c.Email = 'anonymized@example.com';
        c.Phone = null;
        c.FirstName = 'Anonymized';
        c.LastName = 'User';

        update c;

        // Log deletion request
        Privacy_Request__c request = new Privacy_Request__c(
            Contact__c = personId,
            Request_Type__c = 'Right to be Forgotten',
            Processed_Date__c = System.now()
        );
        insert request;
    }
}
```

### Audit Trail

**Track Critical Operations:**
```apex
public class AuditLogger {
    public static void logOperation(String operation, Id recordId, String details) {
        Audit_Log__c log = new Audit_Log__c(
            Operation__c = operation,
            Record_Id__c = recordId,
            User__c = UserInfo.getUserId(),
            Timestamp__c = System.now(),
            Details__c = details
        );
        insert log;
    }
}

// Usage
AuditLogger.logOperation('Account Deleted', accountId, 'Reason: Duplicate');
```

## Checklist for Trusted Pillar

Use this checklist to validate Trusted pillar compliance:

**Security:**
- [ ] All Apex classes declare sharing mode
- [ ] CRUD/FLS checks in all data access code
- [ ] Input validation for user-supplied data
- [ ] No hardcoded credentials
- [ ] Sensitive data encrypted
- [ ] No SOQL injection vulnerabilities
- [ ] No XSS vulnerabilities in LWC

**Reliability:**
- [ ] Comprehensive error handling
- [ ] Graceful degradation for dependencies
- [ ] Transaction management with savepoints
- [ ] Logging without sensitive data
- [ ] User-friendly error messages

**Testing:**
- [ ] Test coverage >90%
- [ ] Positive cases tested
- [ ] Negative cases tested
- [ ] Edge cases tested (bulk, null, invalid)
- [ ] Security tests for permissions
- [ ] Different user profiles tested

**Compliance:**
- [ ] GDPR compliance (if applicable)
- [ ] Audit trail for critical operations
- [ ] Data retention policies implemented
- [ ] Privacy policy documented

## Additional Resources

- [Salesforce Security Guide](https://developer.salesforce.com/docs/atlas.en-us.securityImplGuide.meta/securityImplGuide/)
- [Apex Security Best Practices](https://developer.salesforce.com/docs/atlas.en-us.apexcode.meta/apexcode/apex_security.htm)
- [Lightning Web Component Security](https://developer.salesforce.com/docs/component-library/documentation/en/lwc/lwc.security)
