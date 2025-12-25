# Adaptable Pillar - Detailed Guidance

## Overview

The Adaptable pillar ensures solutions scale with growth and evolve with changing needs. This reference provides comprehensive patterns for bulkification, governor limit optimization, configuration strategies, and upgrade compatibility.

## Bulkification Patterns

### No SOQL/DML in Loops

**The Golden Rule:** Never perform SOQL queries or DML operations inside loops.

**❌ Bad - SOQL in Loop:**
```apex
public void updateAccounts(List<Id> accountIds) {
    for (Id accId : accountIds) {
        Account acc = [SELECT Id, Name FROM Account WHERE Id = :accId]; // ❌ SOQL in loop
        acc.Name = acc.Name + ' - Updated';
        update acc; // ❌ DML in loop
    }
}
```

**✅ Good - Bulk Pattern:**
```apex
public void updateAccounts(List<Id> accountIds) {
    // Single SOQL query
    Map<Id, Account> accountsMap = new Map<Id, Account>([
        SELECT Id, Name
        FROM Account
        WHERE Id IN :accountIds
    ]);

    // Process in memory
    for (Account acc : accountsMap.values()) {
        acc.Name = acc.Name + ' - Updated';
    }

    // Single DML operation
    update accountsMap.values();
}
```

### Collections and Maps

**Use Maps for efficient lookups:**
```apex
// ✅ Good - O(1) lookup time
Map<Id, Account> accountsById = new Map<Id, Account>(accountsList);
Account acc = accountsById.get(someId);

// ❌ Bad - O(n) lookup time
Account acc;
for (Account a : accountsList) {
    if (a.Id == someId) {
        acc = a;
        break;
    }
}
```

## Governor Limits Optimization

### SOQL Limits (100 queries per transaction)

**Use selective filters:**
```apex
// ✅ Good - Indexed fields in WHERE clause
List<Account> accounts = [
    SELECT Id, Name
    FROM Account
    WHERE Industry = :industry  // Indexed field
    AND CreatedDate = TODAY
    LIMIT 200
];

// ❌ Bad - Non-selective query
List<Account> accounts = [
    SELECT Id, Name
    FROM Account
    WHERE Description LIKE '%keyword%'  // Full table scan
];
```

**Use relationship queries instead of multiple queries:**
```apex
// ✅ Good - Single query with subquery
List<Account> accounts = [
    SELECT Id, Name,
        (SELECT Id, FirstName, LastName FROM Contacts),
        (SELECT Id, Name FROM Opportunities)
    FROM Account
    WHERE Id IN :accountIds
];

// ❌ Bad - Multiple queries
List<Account> accounts = [SELECT Id, Name FROM Account WHERE Id IN :accountIds];
Map<Id, List<Contact>> contactsByAccount = new Map<Id, List<Contact>>();
for (Account acc : accounts) {
    contactsByAccount.put(acc.Id, [SELECT Id FROM Contact WHERE AccountId = :acc.Id]);
}
```

### CPU Time Limit (10s sync, 60s async)

**Avoid expensive operations:**
```apex
// ✅ Good - Efficient pattern matching
Pattern emailPattern = Pattern.compile('^[^@]+@[^@]+\\.[^@]+$');
for (String email : emails) {
    if (emailPattern.matcher(email).matches()) {
        // Process
    }
}

// ❌ Bad - Compile pattern in loop
for (String email : emails) {
    Pattern p = Pattern.compile('^[^@]+@[^@]+\\.[^@]+$');
    if (p.matcher(email).matches()) {
        // Process
    }
}
```

**Use async processing for long operations:**
```apex
// >3 seconds → Use Queueable or Batch
public class LongRunningProcess implements Queueable {
    public void execute(QueueableContext context) {
        // CPU time limit: 60 seconds
    }
}
```

### Heap Size Limit (6MB sync, 12MB async)

**Process records in chunks:**
```apex
// ✅ Good - Process in batches
public Database.QueryLocator start(Database.BatchableContext bc) {
    return Database.getQueryLocator([SELECT Id FROM Account]);
}

public void execute(Database.BatchableContext bc, List<Account> scope) {
    // Process up to 200 records
    // Heap cleared after each batch
}

// ❌ Bad - Load all records at once
List<Account> allAccounts = [SELECT Id, Name, Description FROM Account]; // May exceed heap
```

## Configuration Over Customization

### Custom Metadata Types

**Use for deployable configuration:**
```apex
// Define Custom Metadata Type: Integration_Setting__mdt
// Fields: Endpoint__c, Timeout__c, Retry_Count__c

public class IntegrationService {
    private static Integration_Setting__mdt getSettings() {
        return [
            SELECT Endpoint__c, Timeout__c, Retry_Count__c
            FROM Integration_Setting__mdt
            WHERE DeveloperName = 'Production'
            LIMIT 1
        ];
    }

    public static void makeCallout() {
        Integration_Setting__mdt settings = getSettings();

        HttpRequest req = new HttpRequest();
        req.setEndpoint(settings.Endpoint__c);
        req.setTimeout(Integer.valueOf(settings.Timeout__c) * 1000);

        // Make callout with configurable settings
    }
}
```

**Benefits:**
- Deploy with package
- No Apex code changes for config updates
- Type-safe
- Can include relationships

### Feature Flags

**Control feature availability:**
```apex
public class FeatureManager {
    private static Map<String, Boolean> features;

    static {
        features = new Map<String, Boolean>();
        for (Feature_Flag__mdt flag : [SELECT DeveloperName, Enabled__c FROM Feature_Flag__mdt]) {
            features.put(flag.DeveloperName, flag.Enabled__c);
        }
    }

    public static Boolean isEnabled(String featureName) {
        return features.get(featureName) == true;
    }
}

// Usage
if (FeatureManager.isEnabled('NewDashboard')) {
    // Show new dashboard
} else {
    // Show old dashboard
}
```

## Asynchronous Processing

### Future Methods

**For simple async operations:**
```apex
@future(callout=true)
public static void sendEmailNotification(String emailAddress, String subject) {
    // Callout to external email service
    HttpRequest req = new HttpRequest();
    req.setEndpoint('https://api.emailservice.com/send');
    // ...
}

// Limitations:
// - Cannot pass sObjects (only primitives, lists, sets)
// - Cannot chain future calls
// - Limited monitoring
```

### Queueable Apex

**For complex async operations:**
```apex
public class AccountProcessor implements Queueable, Database.AllowsCallouts {
    private List<Id> accountIds;
    private Integer batchNumber;

    public AccountProcessor(List<Id> accountIds, Integer batchNumber) {
        this.accountIds = accountIds;
        this.batchNumber = batchNumber;
    }

    public void execute(QueueableContext context) {
        // Process accounts
        List<Account> accounts = [SELECT Id FROM Account WHERE Id IN :accountIds];

        // Make callout if needed
        makeExternalCallout(accounts);

        // Chain to next batch if needed
        if (hasMoreBatches()) {
            System.enqueueJob(new AccountProcessor(nextBatch(), batchNumber + 1));
        }
    }
}

// Benefits:
// - Can pass sObjects
// - Chaining supported (1 level deep)
// - Better monitoring via Apex Jobs
// - AllowsCallouts interface for callouts
```

### Batch Apex

**For large data volumes:**
```apex
public class AccountBatch implements Database.Batchable<SObject>, Database.Stateful {
    private Integer recordsProcessed = 0;

    public Database.QueryLocator start(Database.BatchableContext bc) {
        return Database.getQueryLocator([
            SELECT Id, Name
            FROM Account
            WHERE Type = 'Customer'
        ]);
    }

    public void execute(Database.BatchableContext bc, List<Account> scope) {
        // Process up to 200 records per batch
        for (Account acc : scope) {
            acc.Name = acc.Name + ' - Processed';
        }

        update scope;
        recordsProcessed += scope.size();
    }

    public void finish(Database.BatchableContext bc) {
        System.debug('Total processed: ' + recordsProcessed);
        // Send completion email
    }
}

// Execute
Database.executeBatch(new AccountBatch(), 200); // Batch size
```

**Batch size optimization:**
- Default: 200
- Reduce for complex processing (50-100)
- Increase for simple operations (up to 2000)
- Monitor heap size and CPU time

### Platform Events

**For event-driven architecture:**
```apex
// Define Platform Event: Account_Update__e
// Fields: Account_Id__c, Action__c

// Publisher
public class AccountEventPublisher {
    public static void publishUpdate(Id accountId, String action) {
        Account_Update__e event = new Account_Update__e(
            Account_Id__c = accountId,
            Action__c = action
        );

        Database.SaveResult result = EventBus.publish(event);

        if (!result.isSuccess()) {
            // Handle error
        }
    }
}

// Subscriber (Trigger)
trigger AccountUpdateSubscriber on Account_Update__e (after insert) {
    for (Account_Update__e event : Trigger.new) {
        // Process event asynchronously
        System.enqueueJob(new ProcessAccountUpdate(event.Account_Id__c));
    }
}
```

## Version Upgrade Compatibility

### Backward Compatibility

**Deprecated methods pattern:**
```apex
public class AccountService {
    // New method
    public static void createAccount(Account acc, Map<String, Object> options) {
        // New implementation
    }

    /**
     * @deprecated Use createAccount(Account, Map<String, Object>) instead
     */
    @deprecated
    public static void createAccount(Account acc, Boolean sendEmail) {
        Map<String, Object> options = new Map<String, Object>{
            'sendEmail' => sendEmail
        };
        createAccount(acc, options);
    }
}
```

### Upgrade Scripts

**Post-install script for package upgrades:**
```apex
global class PackageUpgradeHandler implements InstallHandler {
    global void onInstall(InstallContext context) {
        if (context.previousVersion() == null) {
            // Fresh install
            runFreshInstallSetup();
        } else {
            // Upgrade from previous version
            runUpgradeScript(context.previousVersion());
        }
    }

    private void runUpgradeScript(Version previousVersion) {
        if (previousVersion.compareTo(new Version(2, 0)) < 0) {
            // Upgrade from v1.x to v2.x
            migrateDataToNewSchema();
        }
    }
}
```

## Checklist for Adaptable Pillar

**Bulkification:**
- [ ] No SOQL in loops
- [ ] No DML in loops
- [ ] Collections used for efficient lookups
- [ ] Queries use IN clause for multiple records

**Governor Limits:**
- [ ] SOQL queries <100 per transaction
- [ ] DML statements <150 per transaction
- [ ] CPU time <10s (sync) or <60s (async)
- [ ] Heap size <6MB (sync) or <12MB (async)
- [ ] Queries use selective filters
- [ ] Relationship queries instead of multiple queries

**Configuration:**
- [ ] Custom Metadata for settings
- [ ] Feature flags for rollout control
- [ ] No hardcoded values
- [ ] Configurable by customers

**Asynchronous Processing:**
- [ ] Long operations use async (Queueable/Batch)
- [ ] External callouts are async
- [ ] Bulk operations use Batch Apex
- [ ] Event-driven patterns use Platform Events

**Upgrade Compatibility:**
- [ ] Deprecated methods still work
- [ ] Post-install scripts handle upgrades
- [ ] Data migration automated
- [ ] Breaking changes documented

## Additional Resources

- [Apex Governor Limits](https://developer.salesforce.com/docs/atlas.en-us.apexcode.meta/apexcode/apex_gov_limits.htm)
- [Asynchronous Apex](https://developer.salesforce.com/docs/atlas.en-us.apexcode.meta/apexcode/apex_async_overview.htm)
- [Custom Metadata Types](https://help.salesforce.com/s/articleView?id=sf.custommetadatatypes_overview.htm)
