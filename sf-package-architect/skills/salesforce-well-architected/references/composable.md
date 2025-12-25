# Composable Pillar - Detailed Guidance

## Overview

The Composable pillar focuses on modular architecture, reusability, and integration with the Salesforce ecosystem. This reference provides comprehensive patterns for layered architecture, component design, and standard interfaces.

## Layered Architecture

### Three-Layer Pattern

**Separation of Concerns:**

1. **Service Layer** - Business logic orchestration
2. **Domain Layer** - Business rules and validations
3. **Selector Layer** - Data access and queries

```
Controllers/Triggers
        ↓
  Service Layer (Orchestration)
        ↓
  Domain Layer (Business Rules)
        ↓
  Selector Layer (Data Access)
        ↓
    Database
```

### Service Layer

**Purpose:** Orchestrate business processes, coordinate between layers

```apex
public with sharing class AccountService {
    /**
     * Creates accounts with related contacts
     * Orchestrates: validation → creation → notification
     */
    public static List<Account> createAccountsWithContacts(
        List<AccountWrapper> accountData
    ) {
        // 1. Validate inputs
        AccountDomain.validateAccountData(accountData);

        // 2. Create accounts
        List<Account> accounts = buildAccounts(accountData);
        insert accounts;

        // 3. Create related contacts
        List<Contact> contacts = buildContacts(accounts, accountData);
        insert contacts;

        // 4. Send notifications
        NotificationService.sendWelcomeEmails(accounts);

        return accounts;
    }

    private static List<Account> buildAccounts(List<AccountWrapper> data) {
        List<Account> accounts = new List<Account>();
        for (AccountWrapper wrapper : data) {
            accounts.add(new Account(
                Name = wrapper.name,
                Industry = wrapper.industry
            ));
        }
        return accounts;
    }
}
```

**Service Layer Principles:**
- No SOQL queries (delegate to Selectors)
- No business rules (delegate to Domain)
- Focus on workflow orchestration
- Handle transactions
- Coordinate between multiple domains

### Domain Layer

**Purpose:** Enforce business rules and validations

```apex
public class AccountDomain {
    private List<Account> accounts;

    public AccountDomain(List<Account> accounts) {
        this.accounts = accounts;
    }

    /**
     * Apply business rules before insert
     */
    public void onBeforeInsert() {
        validateRequiredFields();
        enforceNamingConvention();
        setDefaults();
    }

    /**
     * Apply business rules before update
     */
    public void onBeforeUpdate(Map<Id, Account> oldMap) {
        validateStatusTransitions(oldMap);
        preventNameChange(oldMap);
    }

    private void validateRequiredFields() {
        for (Account acc : accounts) {
            if (String.isBlank(acc.Name)) {
                acc.addError('Name is required');
            }
            if (String.isBlank(acc.Industry)) {
                acc.addError('Industry is required');
            }
        }
    }

    private void enforceNamingConvention() {
        Pattern validName = Pattern.compile('^[A-Z][a-zA-Z0-9\\s]+$');
        for (Account acc : accounts) {
            if (!validName.matcher(acc.Name).matches()) {
                acc.Name.addError('Name must start with capital letter');
            }
        }
    }

    private void setDefaults() {
        for (Account acc : accounts) {
            if (acc.Rating == null) {
                acc.Rating = 'Warm';
            }
        }
    }
}
```

**Domain Layer Principles:**
- Encapsulate business rules
- No SOQL queries
- Validate data integrity
- Enforce business constraints
- Reusable across services

### Selector Layer

**Purpose:** Centralize data access, enforce security

```apex
public with sharing class AccountsSelector {
    /**
     * Select accounts by Ids with standard fields
     */
    public List<Account> selectById(Set<Id> accountIds) {
        return selectById(accountIds, true);
    }

    /**
     * Select accounts by Ids
     * @param accountIds Set of account Ids
     * @param includeContacts Include related contacts
     */
    public List<Account> selectById(Set<Id> accountIds, Boolean includeContacts) {
        if (!Schema.sObjectType.Account.isAccessible()) {
            throw new SecurityException('Insufficient permissions');
        }

        String query = 'SELECT Id, Name, Industry, BillingCity';

        if (includeContacts) {
            query += ', (SELECT Id, FirstName, LastName FROM Contacts)';
        }

        query += ' FROM Account WHERE Id IN :accountIds WITH SECURITY_ENFORCED';

        return Database.query(query);
    }

    /**
     * Select accounts by industry
     */
    public List<Account> selectByIndustry(String industry) {
        return [
            SELECT Id, Name, Industry
            FROM Account
            WHERE Industry = :industry
            WITH SECURITY_ENFORCED
            ORDER BY Name
        ];
    }

    /**
     * Select accounts created today
     */
    public List<Account> selectCreatedToday() {
        return [
            SELECT Id, Name, CreatedDate
            FROM Account
            WHERE CreatedDate = TODAY
            WITH SECURITY_ENFORCED
        ];
    }
}
```

**Selector Layer Principles:**
- All SOQL queries here
- Enforce CRUD/FLS
- Reusable query methods
- Consistent security model
- No business logic

## LWC Component Patterns

### Container/Presentational Pattern

**Container (Smart Component):**
```javascript
// accountDashboard.js
import { LightningElement, wire } from 'lwc';
import getAccounts from '@salesforce/apex/AccountController.getAccounts';

export default class AccountDashboard extends LightningElement {
    accounts;
    error;

    @wire(getAccounts)
    wiredAccounts({ error, data }) {
        if (data) {
            this.accounts = data;
        } else if (error) {
            this.error = error;
        }
    }

    handleRefresh() {
        // Business logic
        refreshApex(this.wiredAccounts);
    }
}
```

```html
<!-- accountDashboard.html -->
<template>
    <c-account-list
        accounts={accounts}
        onrefresh={handleRefresh}>
    </c-account-list>
</template>
```

**Presentational (Dumb Component):**
```javascript
// accountList.js
import { LightningElement, api } from 'lwc';

export default class AccountList extends LightningElement {
    @api accounts;

    handleRefreshClick() {
        // Fire event up to container
        this.dispatchEvent(new CustomEvent('refresh'));
    }
}
```

```html
<!-- accountList.html -->
<template>
    <lightning-card title="Accounts">
        <lightning-button
            slot="actions"
            label="Refresh"
            onclick={handleRefreshClick}>
        </lightning-button>

        <template for:each={accounts} for:item="account">
            <div key={account.Id}>{account.Name}</div>
        </template>
    </lightning-card>
</template>
```

**Benefits:**
- Presentational components are reusable
- Easy to test
- Clear data flow
- Separation of concerns

### Composition Pattern

**Build complex UIs from simple components:**

```html
<!-- dashboardPage.html -->
<template>
    <div class="slds-grid slds-wrap">
        <div class="slds-col slds-size_1-of-1">
            <c-dashboard-header title="Sales Dashboard"></c-dashboard-header>
        </div>

        <div class="slds-col slds-size_1-of-2">
            <c-account-list accounts={accounts}></c-account-list>
        </div>

        <div class="slds-col slds-size_1-of-2">
            <c-opportunity-list opportunities={opportunities}></c-opportunity-list>
        </div>

        <div class="slds-col slds-size_1-of-1">
            <c-dashboard-footer></c-dashboard-footer>
        </div>
    </div>
</template>
```

## Standard Interfaces

### Callable Interface

**For dynamic invocation:**

```apex
global class AccountOperations implements Callable {
    global Object call(String action, Map<String, Object> args) {
        switch on action {
            when 'createAccount' {
                return createAccount((Map<String, Object>) args.get('accountData'));
            }
            when 'updateAccount' {
                return updateAccount(
                    (Id) args.get('accountId'),
                    (Map<String, Object>) args.get('accountData')
                );
            }
            when else {
                throw new ExtensionMalformatedException('Method not implemented');
            }
        }
    }

    private Account createAccount(Map<String, Object> data) {
        Account acc = new Account(
            Name = (String) data.get('name'),
            Industry = (String) data.get('industry')
        );
        insert acc;
        return acc;
    }
}

// Usage
Callable extension = (Callable) Type.forName('AccountOperations').newInstance();
Object result = extension.call('createAccount', new Map<String, Object>{
    'accountData' => new Map<String, Object>{ 'name' => 'Test', 'industry' => 'Tech' }
});
```

### Queueable Interface

**For async processing:**

```apex
public class AccountProcessor implements Queueable, Database.AllowsCallouts {
    private List<Id> accountIds;

    public AccountProcessor(List<Id> accountIds) {
        this.accountIds = accountIds;
    }

    public void execute(QueueableContext context) {
        List<Account> accounts = new AccountsSelector().selectById(
            new Set<Id>(accountIds)
        );

        // Process accounts
        for (Account acc : accounts) {
            enrichAccountData(acc);
        }

        update accounts;
    }

    private void enrichAccountData(Account acc) {
        // External API callout
        Http http = new Http();
        HttpRequest req = new HttpRequest();
        req.setEndpoint('https://api.example.com/enrich');
        req.setMethod('POST');
        // Make callout
    }
}
```

### Invocable Methods

**For Flow integration:**

```apex
public class FlowActions {
    @InvocableMethod(
        label='Create Account with Contacts'
        description='Creates an account and related contacts'
        category='Account'
    )
    public static List<Result> createAccountWithContacts(List<Request> requests) {
        List<Result> results = new List<Result>();

        for (Request req : requests) {
            Account acc = new Account(Name = req.accountName);
            insert acc;

            List<Contact> contacts = new List<Contact>();
            for (String contactName : req.contactNames) {
                contacts.add(new Contact(
                    AccountId = acc.Id,
                    LastName = contactName
                ));
            }
            insert contacts;

            Result result = new Result();
            result.accountId = acc.Id;
            results.add(result);
        }

        return results;
    }

    public class Request {
        @InvocableVariable(required=true)
        public String accountName;

        @InvocableVariable
        public List<String> contactNames;
    }

    public class Result {
        @InvocableVariable
        public Id accountId;
    }
}
```

## Checklist for Composable Pillar

**Architecture:**
- [ ] Service layer for orchestration
- [ ] Domain layer for business rules
- [ ] Selector layer for data access
- [ ] Clear separation of concerns
- [ ] No SOQL in services or domain

**LWC Components:**
- [ ] Container/presentational pattern used
- [ ] Components are small and focused
- [ ] Components are reusable
- [ ] Clear component APIs
- [ ] Composition over inheritance

**Standard Interfaces:**
- [ ] Callable for extensibility
- [ ] Queueable for async processing
- [ ] Invocable methods for Flow integration
- [ ] Batchable for bulk operations
- [ ] Standard naming conventions

**Reusability:**
- [ ] Utility classes for common operations
- [ ] Shared components documented
- [ ] Extension points clearly marked
- [ ] APIs well-defined

## Additional Resources

- [Separation of Concerns](https://trailhead.salesforce.com/content/learn/modules/apex_patterns_dsl)
- [Lightning Web Components Best Practices](https://developer.salesforce.com/docs/component-library/documentation/en/lwc/lwc.create_components)
