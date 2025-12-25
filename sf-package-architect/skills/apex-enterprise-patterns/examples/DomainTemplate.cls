/**
 * @description Template for Domain pattern implementation
 * Contains business logic for a single SObject type
 * Handles validation, calculations, and record-level operations
 */
public with sharing class DomainTemplate {

    private List<Account> records;
    private Map<Id, Account> existingRecords;

    /**
     * @description Constructor accepting collection for bulkification
     * @param records List of Account records to process
     */
    public DomainTemplate(List<Account> records) {
        this.records = records;
        this.existingRecords = new Map<Id, Account>();
    }

    /**
     * @description Constructor with existing records for update scenarios
     * @param records List of Account records being updated
     * @param existingRecords Map of existing records before changes
     */
    public DomainTemplate(List<Account> records, Map<Id, Account> existingRecords) {
        this.records = records;
        this.existingRecords = existingRecords;
    }

    /**
     * @description Validate all records before DML
     * Enforces business rules and data quality requirements
     */
    public void validateRecords() {
        for (Account acc : records) {
            validateRequiredFields(acc);
            validateBusinessRules(acc);
            validateDataFormats(acc);
        }
    }

    /**
     * @description Validate required fields are populated
     * @param acc Account record to validate
     */
    private void validateRequiredFields(Account acc) {
        if (String.isBlank(acc.Name)) {
            acc.addError('Account Name is required');
        }

        if (String.isBlank(acc.Type)) {
            acc.Type.addError('Account Type must be selected');
        }

        // Validate conditional requirements
        if (acc.Type == 'Customer' && String.isBlank(acc.Industry)) {
            acc.Industry.addError('Industry is required for Customer accounts');
        }
    }

    /**
     * @description Validate business rules specific to domain
     * @param acc Account record to validate
     */
    private void validateBusinessRules(Account acc) {
        // Example: Prevent changing account type if opportunities exist
        if (existingRecords.containsKey(acc.Id)) {
            Account oldRecord = existingRecords.get(acc.Id);

            if (acc.Type != oldRecord.Type && hasOpenOpportunities(acc.Id)) {
                acc.Type.addError('Cannot change Account Type with open Opportunities');
            }
        }

        // Example: Annual revenue validation
        if (acc.AnnualRevenue != null && acc.AnnualRevenue < 0) {
            acc.AnnualRevenue.addError('Annual Revenue cannot be negative');
        }

        // Example: Employee count validation
        if (acc.NumberOfEmployees != null && acc.NumberOfEmployees < 1) {
            acc.NumberOfEmployees.addError('Number of Employees must be at least 1');
        }
    }

    /**
     * @description Validate data formats (phone, email, website, etc.)
     * @param acc Account record to validate
     */
    private void validateDataFormats(Account acc) {
        // Phone format validation
        if (String.isNotBlank(acc.Phone) && !isValidPhone(acc.Phone)) {
            acc.Phone.addError('Invalid phone number format');
        }

        // Website URL validation
        if (String.isNotBlank(acc.Website) && !isValidUrl(acc.Website)) {
            acc.Website.addError('Invalid website URL format');
        }
    }

    /**
     * @description Apply default values for new records
     */
    public void applyDefaults() {
        for (Account acc : records) {
            // Only apply defaults for new records (no Id)
            if (acc.Id == null) {
                if (String.isBlank(acc.Type)) {
                    acc.Type = 'Prospect';
                }

                if (String.isBlank(acc.Rating)) {
                    acc.Rating = 'Cold';
                }

                if (acc.AnnualRevenue == null) {
                    acc.AnnualRevenue = 0;
                }
            }
        }
    }

    /**
     * @description Calculate derived field values
     * Execute business logic that sets field values based on other fields
     */
    public void calculateFields() {
        for (Account acc : records) {
            // Example: Calculate tier based on annual revenue
            if (acc.AnnualRevenue != null) {
                if (acc.AnnualRevenue >= 10000000) {
                    acc.Customer_Tier__c = 'Enterprise';
                } else if (acc.AnnualRevenue >= 1000000) {
                    acc.Customer_Tier__c = 'Mid-Market';
                } else {
                    acc.Customer_Tier__c = 'Small Business';
                }
            }

            // Example: Set priority based on multiple factors
            calculatePriority(acc);
        }
    }

    /**
     * @description Calculate account priority based on business criteria
     * @param acc Account record to calculate priority for
     */
    private void calculatePriority(Account acc) {
        Integer priorityScore = 0;

        if (acc.Type == 'Customer') {
            priorityScore += 10;
        }

        if (acc.AnnualRevenue != null && acc.AnnualRevenue > 5000000) {
            priorityScore += 20;
        }

        if (acc.NumberOfEmployees != null && acc.NumberOfEmployees > 500) {
            priorityScore += 15;
        }

        // Set priority field based on score
        if (priorityScore >= 30) {
            acc.Priority__c = 'High';
        } else if (priorityScore >= 15) {
            acc.Priority__c = 'Medium';
        } else {
            acc.Priority__c = 'Low';
        }
    }

    /**
     * @description Process records before insert
     * Called from trigger before insert
     */
    public void onBeforeInsert() {
        validateRecords();
        applyDefaults();
        calculateFields();
    }

    /**
     * @description Process records before update
     * Called from trigger before update
     */
    public void onBeforeUpdate() {
        validateRecords();
        calculateFields();
        enforceFieldLevelSecurity();
    }

    /**
     * @description Process records after insert
     * Called from trigger after insert
     */
    public void onAfterInsert() {
        // Example: Create related records, publish events, etc.
        createDefaultContacts();
    }

    /**
     * @description Process records after update
     * Called from trigger after update
     */
    public void onAfterUpdate() {
        // Example: Update related records, send notifications, etc.
        notifyOwnerOfCriticalChanges();
    }

    /**
     * @description Enforce field-level security before update
     */
    private void enforceFieldLevelSecurity() {
        // Use stripInaccessible for automatic FLS enforcement
        SObjectAccessDecision decision = Security.stripInaccessible(
            AccessType.UPDATABLE,
            records
        );

        // Replace records with sanitized version
        this.records = decision.getRecords();

        // Check if critical fields were removed
        Map<String, Set<String>> removedFields = decision.getRemovedFields();
        if (!removedFields.isEmpty()) {
            // Log or handle removed fields
            System.debug('Fields removed due to FLS: ' + removedFields);
        }
    }

    /**
     * @description Create default contacts for new accounts
     */
    private void createDefaultContacts() {
        List<Contact> contactsToInsert = new List<Contact>();

        for (Account acc : records) {
            // Only create for specific account types
            if (acc.Type == 'Customer' || acc.Type == 'Partner') {
                Contact defaultContact = new Contact(
                    AccountId = acc.Id,
                    LastName = acc.Name + ' - Primary Contact',
                    Email = 'primary@' + (acc.Website != null ? acc.Website.toLowerCase() : 'example.com')
                );
                contactsToInsert.add(defaultContact);
            }
        }

        if (!contactsToInsert.isEmpty()) {
            insert contactsToInsert;
        }
    }

    /**
     * @description Notify account owner of critical changes
     */
    private void notifyOwnerOfCriticalChanges() {
        List<Messaging.SingleEmailMessage> emails = new List<Messaging.SingleEmailMessage>();

        for (Account acc : records) {
            if (existingRecords.containsKey(acc.Id)) {
                Account oldRecord = existingRecords.get(acc.Id);

                // Check if critical field changed
                if (isCriticalChange(acc, oldRecord)) {
                    // Create email notification (simplified example)
                    Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
                    email.setTargetObjectId(acc.OwnerId);
                    email.setSubject('Critical change to Account: ' + acc.Name);
                    email.setSaveAsActivity(false);
                    emails.add(email);
                }
            }
        }

        if (!emails.isEmpty()) {
            Messaging.sendEmail(emails);
        }
    }

    /**
     * @description Check if account has open opportunities
     * @param accountId Account Id to check
     * @return True if open opportunities exist
     */
    private Boolean hasOpenOpportunities(Id accountId) {
        // This would typically call a selector
        // Simplified for template example
        return [
            SELECT COUNT()
            FROM Opportunity
            WHERE AccountId = :accountId
              AND IsClosed = false
            WITH SECURITY_ENFORCED
        ] > 0;
    }

    /**
     * @description Determine if change is critical and requires notification
     * @param newRecord Updated record
     * @param oldRecord Original record
     * @return True if critical change occurred
     */
    private Boolean isCriticalChange(Account newRecord, Account oldRecord) {
        return newRecord.Type != oldRecord.Type ||
               newRecord.OwnerId != oldRecord.OwnerId ||
               (newRecord.AnnualRevenue != null &&
                oldRecord.AnnualRevenue != null &&
                Math.abs(newRecord.AnnualRevenue - oldRecord.AnnualRevenue) > 1000000);
    }

    /**
     * @description Validate phone number format
     * @param phone Phone number to validate
     * @return True if valid format
     */
    private Boolean isValidPhone(String phone) {
        // Simplified phone validation - adjust regex as needed
        Pattern phonePattern = Pattern.compile('^[0-9\\-\\(\\)\\s\\+]+$');
        return phonePattern.matcher(phone).matches();
    }

    /**
     * @description Validate URL format
     * @param url URL to validate
     * @return True if valid format
     */
    private Boolean isValidUrl(String url) {
        // Simplified URL validation
        return url.startsWithIgnoreCase('http://') ||
               url.startsWithIgnoreCase('https://') ||
               url.startsWithIgnoreCase('www.');
    }
}
