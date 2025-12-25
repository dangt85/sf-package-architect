/**
 * @description Template for Service pattern implementation
 * Orchestrates complex business processes across multiple SObjects
 * Manages transactions and coordinates domain classes
 */
public with sharing class ServiceTemplate {

    /**
     * @description Create account with related contacts and opportunities
     * Demonstrates transaction management and multi-object coordination
     * @param request Request wrapper containing account and related data
     * @return Result wrapper with created records and status
     */
    public static CreateAccountResult createAccountWithRelatedRecords(CreateAccountRequest request) {
        // Validate input
        if (request == null || request.account == null) {
            throw new ServiceException('Account data is required');
        }

        // Create savepoint for transaction rollback if needed
        Savepoint sp = Database.setSavepoint();

        try {
            // Process account through domain layer
            DomainTemplate accountDomain = new DomainTemplate(
                new List<Account>{ request.account }
            );
            accountDomain.onBeforeInsert();

            // Check CRUD permissions
            if (!Schema.sObjectType.Account.isCreateable()) {
                throw new NoAccessException('Insufficient privileges to create Account');
            }

            // Insert account
            insert request.account;

            // Process related contacts
            List<Contact> contacts = new List<Contact>();
            if (request.contacts != null && !request.contacts.isEmpty()) {
                for (Contact con : request.contacts) {
                    con.AccountId = request.account.Id;
                }

                // Validate contacts through domain layer
                ContactDomain contactDomain = new ContactDomain(request.contacts);
                contactDomain.onBeforeInsert();

                // Check CRUD for contacts
                if (!Schema.sObjectType.Contact.isCreateable()) {
                    throw new NoAccessException('Insufficient privileges to create Contacts');
                }

                insert request.contacts;
                contacts = request.contacts;
            }

            // Process related opportunities
            List<Opportunity> opportunities = new List<Opportunity>();
            if (request.opportunities != null && !request.opportunities.isEmpty()) {
                for (Opportunity opp : request.opportunities) {
                    opp.AccountId = request.account.Id;
                }

                // Validate opportunities through domain layer
                OpportunityDomain oppDomain = new OpportunityDomain(request.opportunities);
                oppDomain.onBeforeInsert();

                // Check CRUD for opportunities
                if (!Schema.sObjectType.Opportunity.isCreateable()) {
                    throw new NoAccessException('Insufficient privileges to create Opportunities');
                }

                insert request.opportunities;
                opportunities = request.opportunities;
            }

            // Return success result
            return new CreateAccountResult(
                true,
                'Account created successfully',
                request.account,
                contacts,
                opportunities
            );

        } catch (Exception e) {
            // Rollback transaction on error
            Database.rollback(sp);

            // Log error for monitoring
            logError('createAccountWithRelatedRecords', e);

            // Wrap and throw service exception
            throw new ServiceException(
                'Failed to create account: ' + e.getMessage(),
                e
            );
        }
    }

    /**
     * @description Update accounts in bulk with validation
     * Demonstrates bulk processing and partial success handling
     * @param accounts List of accounts to update
     * @param allOrNone True to rollback all on any failure, false for partial success
     * @return Result containing successful and failed updates
     */
    public static BulkUpdateResult updateAccounts(
        List<Account> accounts,
        Boolean allOrNone
    ) {
        if (accounts == null || accounts.isEmpty()) {
            throw new ServiceException('No accounts provided for update');
        }

        // Query existing records for comparison
        Set<Id> accountIds = new Map<Id, Account>(accounts).keySet();
        Map<Id, Account> existingAccounts = new Map<Id, Account>(
            [SELECT Id, Name, Type, Industry FROM Account WHERE Id IN :accountIds WITH SECURITY_ENFORCED]
        );

        // Process through domain layer
        DomainTemplate accountDomain = new DomainTemplate(accounts, existingAccounts);
        accountDomain.onBeforeUpdate();

        // Check CRUD permissions
        if (!Schema.sObjectType.Account.isUpdateable()) {
            throw new NoAccessException('Insufficient privileges to update Accounts');
        }

        // Execute DML with partial success option
        Database.SaveResult[] results = Database.update(accounts, allOrNone);

        // Process results
        List<Account> successfulUpdates = new List<Account>();
        List<FailedRecord> failedUpdates = new List<FailedRecord>();

        for (Integer i = 0; i < results.size(); i++) {
            if (results[i].isSuccess()) {
                successfulUpdates.add(accounts[i]);
            } else {
                // Collect error details
                List<String> errors = new List<String>();
                for (Database.Error err : results[i].getErrors()) {
                    errors.add(err.getMessage());
                }

                failedUpdates.add(new FailedRecord(
                    accounts[i].Id,
                    accounts[i].Name,
                    String.join(errors, '; ')
                ));
            }
        }

        return new BulkUpdateResult(successfulUpdates, failedUpdates);
    }

    /**
     * @description Process account hierarchy updates
     * Demonstrates complex multi-level processing
     * @param topLevelAccountId Id of the top-level account
     * @param updateCriteria Criteria for cascading updates
     */
    public static void processAccountHierarchy(
        Id topLevelAccountId,
        HierarchyUpdateCriteria updateCriteria
    ) {
        if (topLevelAccountId == null) {
            throw new ServiceException('Top-level account Id is required');
        }

        // Query account hierarchy using selector
        SelectorTemplate selector = new SelectorTemplate();
        List<Account> hierarchyAccounts = queryAccountHierarchy(topLevelAccountId);

        if (hierarchyAccounts.isEmpty()) {
            return; // No accounts in hierarchy
        }

        // Apply updates based on criteria
        for (Account acc : hierarchyAccounts) {
            if (updateCriteria.updateIndustry) {
                acc.Industry = updateCriteria.newIndustry;
            }

            if (updateCriteria.updateRating) {
                acc.Rating = updateCriteria.newRating;
            }

            if (updateCriteria.updateOwner && updateCriteria.newOwnerId != null) {
                acc.OwnerId = updateCriteria.newOwnerId;
            }
        }

        // Process through domain and update
        updateAccounts(hierarchyAccounts, false);
    }

    /**
     * @description Merge duplicate accounts
     * Demonstrates complex data consolidation
     * @param masterAccountId Account to keep
     * @param duplicateAccountIds Accounts to merge into master
     */
    public static void mergeDuplicateAccounts(
        Id masterAccountId,
        List<Id> duplicateAccountIds
    ) {
        if (masterAccountId == null || duplicateAccountIds == null || duplicateAccountIds.isEmpty()) {
            throw new ServiceException('Master and duplicate account Ids are required');
        }

        // Check merge permissions
        if (!Schema.sObjectType.Account.isDeletable()) {
            throw new NoAccessException('Insufficient privileges to merge Accounts');
        }

        Savepoint sp = Database.setSavepoint();

        try {
            // Query all accounts
            Set<Id> allIds = new Set<Id>{ masterAccountId };
            allIds.addAll(duplicateAccountIds);

            SelectorTemplate selector = new SelectorTemplate();
            List<Account> accounts = selector.selectById(allIds);

            Account masterAccount;
            List<Account> duplicateAccounts = new List<Account>();

            for (Account acc : accounts) {
                if (acc.Id == masterAccountId) {
                    masterAccount = acc;
                } else {
                    duplicateAccounts.add(acc);
                }
            }

            // Reparent related records (contacts, opportunities, cases, etc.)
            reparentRelatedRecords(masterAccountId, duplicateAccountIds);

            // Delete duplicate accounts
            delete duplicateAccounts;

        } catch (Exception e) {
            Database.rollback(sp);
            logError('mergeDuplicateAccounts', e);
            throw new ServiceException('Failed to merge accounts: ' + e.getMessage(), e);
        }
    }

    /**
     * @description Reparent related records during merge
     * @param masterAccountId Target account Id
     * @param duplicateAccountIds Source account Ids
     */
    private static void reparentRelatedRecords(Id masterAccountId, List<Id> duplicateAccountIds) {
        // Reparent contacts
        List<Contact> contacts = [
            SELECT Id, AccountId FROM Contact
            WHERE AccountId IN :duplicateAccountIds
            WITH SECURITY_ENFORCED
        ];

        for (Contact con : contacts) {
            con.AccountId = masterAccountId;
        }

        if (!contacts.isEmpty() && Schema.sObjectType.Contact.isUpdateable()) {
            update contacts;
        }

        // Reparent opportunities
        List<Opportunity> opportunities = [
            SELECT Id, AccountId FROM Opportunity
            WHERE AccountId IN :duplicateAccountIds
            WITH SECURITY_ENFORCED
        ];

        for (Opportunity opp : opportunities) {
            opp.AccountId = masterAccountId;
        }

        if (!opportunities.isEmpty() && Schema.sObjectType.Opportunity.isUpdateable()) {
            update opportunities;
        }

        // Additional related objects as needed (Cases, Orders, etc.)
    }

    /**
     * @description Query account hierarchy recursively
     * @param topLevelAccountId Starting account Id
     * @return List of all accounts in hierarchy
     */
    private static List<Account> queryAccountHierarchy(Id topLevelAccountId) {
        // Simplified hierarchy query - adjust based on actual hierarchy structure
        return [
            SELECT Id, Name, Type, Industry, Rating, OwnerId, ParentId
            FROM Account
            WHERE Id = :topLevelAccountId
               OR ParentId = :topLevelAccountId
            WITH SECURITY_ENFORCED
        ];
    }

    /**
     * @description Log error for monitoring and debugging
     * @param methodName Method where error occurred
     * @param ex Exception to log
     */
    private static void logError(String methodName, Exception ex) {
        // In production, log to custom object, platform events, or external system
        System.debug(LoggingLevel.ERROR,
            'Error in ' + methodName + ': ' + ex.getMessage() + '\n' + ex.getStackTraceString()
        );

        // Example: Create error log record (if custom object exists)
        // Error_Log__c log = new Error_Log__c(
        //     Method_Name__c = methodName,
        //     Error_Message__c = ex.getMessage(),
        //     Stack_Trace__c = ex.getStackTraceString()
        // );
        // insert log;
    }

    // ===== Request/Response Wrapper Classes =====

    /**
     * @description Request wrapper for account creation
     */
    public class CreateAccountRequest {
        public Account account { get; set; }
        public List<Contact> contacts { get; set; }
        public List<Opportunity> opportunities { get; set; }

        public CreateAccountRequest(Account account) {
            this.account = account;
            this.contacts = new List<Contact>();
            this.opportunities = new List<Opportunity>();
        }
    }

    /**
     * @description Result wrapper for account creation
     */
    public class CreateAccountResult {
        public Boolean success { get; set; }
        public String message { get; set; }
        public Account account { get; set; }
        public List<Contact> contacts { get; set; }
        public List<Opportunity> opportunities { get; set; }

        public CreateAccountResult(
            Boolean success,
            String message,
            Account account,
            List<Contact> contacts,
            List<Opportunity> opportunities
        ) {
            this.success = success;
            this.message = message;
            this.account = account;
            this.contacts = contacts;
            this.opportunities = opportunities;
        }
    }

    /**
     * @description Result wrapper for bulk updates
     */
    public class BulkUpdateResult {
        public List<Account> successfulUpdates { get; set; }
        public List<FailedRecord> failedUpdates { get; set; }
        public Integer successCount { get; set; }
        public Integer failureCount { get; set; }

        public BulkUpdateResult(
            List<Account> successfulUpdates,
            List<FailedRecord> failedUpdates
        ) {
            this.successfulUpdates = successfulUpdates;
            this.failedUpdates = failedUpdates;
            this.successCount = successfulUpdates.size();
            this.failureCount = failedUpdates.size();
        }
    }

    /**
     * @description Failed record details
     */
    public class FailedRecord {
        public Id recordId { get; set; }
        public String recordName { get; set; }
        public String errorMessage { get; set; }

        public FailedRecord(Id recordId, String recordName, String errorMessage) {
            this.recordId = recordId;
            this.recordName = recordName;
            this.errorMessage = errorMessage;
        }
    }

    /**
     * @description Hierarchy update criteria
     */
    public class HierarchyUpdateCriteria {
        public Boolean updateIndustry { get; set; }
        public String newIndustry { get; set; }
        public Boolean updateRating { get; set; }
        public String newRating { get; set; }
        public Boolean updateOwner { get; set; }
        public Id newOwnerId { get; set; }
    }

    /**
     * @description Custom service exception
     */
    public class ServiceException extends Exception {}

    /**
     * @description Custom no access exception
     */
    public class NoAccessException extends Exception {}

    // ===== Stub Domain Classes for Template Example =====

    /**
     * @description Stub ContactDomain for template demonstration
     */
    private class ContactDomain {
        private List<Contact> records;

        public ContactDomain(List<Contact> records) {
            this.records = records;
        }

        public void onBeforeInsert() {
            // Validate contacts
            for (Contact con : records) {
                if (String.isBlank(con.LastName)) {
                    con.addError('Last Name is required');
                }
            }
        }
    }

    /**
     * @description Stub OpportunityDomain for template demonstration
     */
    private class OpportunityDomain {
        private List<Opportunity> records;

        public OpportunityDomain(List<Opportunity> records) {
            this.records = records;
        }

        public void onBeforeInsert() {
            // Validate opportunities
            for (Opportunity opp : records) {
                if (String.isBlank(opp.Name)) {
                    opp.addError('Opportunity Name is required');
                }
                if (opp.CloseDate == null) {
                    opp.addError('Close Date is required');
                }
                if (String.isBlank(opp.StageName)) {
                    opp.addError('Stage is required');
                }
            }
        }
    }
}
