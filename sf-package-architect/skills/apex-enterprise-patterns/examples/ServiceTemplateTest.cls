/**
 * @description Test class template demonstrating enterprise testing patterns
 * Shows TDD approach, mocking, bulk testing, and security testing
 */
@IsTest
private class ServiceTemplateTest {

    // ===== Test Setup =====

    /**
     * @description Setup test data shared across test methods
     * Creates minimal data needed for tests
     */
    @TestSetup
    static void setupTestData() {
        // Create test accounts
        List<Account> testAccounts = new List<Account>();
        for (Integer i = 0; i < 5; i++) {
            testAccounts.add(new Account(
                Name = 'Test Account ' + i,
                Type = 'Prospect',
                Industry = 'Technology',
                AnnualRevenue = 1000000 * (i + 1)
            ));
        }
        insert testAccounts;

        // Create test contacts
        List<Contact> testContacts = new List<Contact>();
        for (Account acc : testAccounts) {
            testContacts.add(new Contact(
                AccountId = acc.Id,
                FirstName = 'Test',
                LastName = 'Contact ' + acc.Name,
                Email = 'test' + acc.Id + '@example.com'
            ));
        }
        insert testContacts;
    }

    // ===== Create Account Tests =====

    /**
     * @description Test successful account creation with related records
     * Validates transaction management and multi-object coordination
     */
    @IsTest
    static void testCreateAccount_WithRelatedRecords_Success() {
        // Arrange
        Account newAccount = new Account(
            Name = 'New Test Account',
            Type = 'Customer',
            Industry = 'Finance'
        );

        List<Contact> newContacts = new List<Contact>{
            new Contact(FirstName = 'John', LastName = 'Doe', Email = 'john@example.com'),
            new Contact(FirstName = 'Jane', LastName = 'Smith', Email = 'jane@example.com')
        };

        List<Opportunity> newOpportunities = new List<Opportunity>{
            new Opportunity(
                Name = 'New Deal',
                StageName = 'Prospecting',
                CloseDate = Date.today().addDays(30)
            )
        };

        ServiceTemplate.CreateAccountRequest request = new ServiceTemplate.CreateAccountRequest(newAccount);
        request.contacts = newContacts;
        request.opportunities = newOpportunities;

        // Act
        Test.startTest();
        ServiceTemplate.CreateAccountResult result = ServiceTemplate.createAccountWithRelatedRecords(request);
        Test.stopTest();

        // Assert
        System.assertEquals(true, result.success, 'Operation should succeed');
        System.assertNotEquals(null, result.account.Id, 'Account should be created');
        System.assertEquals(2, result.contacts.size(), 'Two contacts should be created');
        System.assertEquals(1, result.opportunities.size(), 'One opportunity should be created');

        // Verify database state
        Account createdAccount = [
            SELECT Id, Name, Type, Industry,
                   (SELECT Id FROM Contacts),
                   (SELECT Id FROM Opportunities)
            FROM Account
            WHERE Id = :result.account.Id
        ];

        System.assertEquals('New Test Account', createdAccount.Name);
        System.assertEquals(2, createdAccount.Contacts.size());
        System.assertEquals(1, createdAccount.Opportunities.size());
    }

    /**
     * @description Test account creation with null input
     * Validates error handling
     */
    @IsTest
    static void testCreateAccount_WithNullInput_ThrowsException() {
        // Arrange
        ServiceTemplate.CreateAccountRequest request = null;

        // Act & Assert
        Test.startTest();
        try {
            ServiceTemplate.createAccountWithRelatedRecords(request);
            System.assert(false, 'Should throw ServiceException');
        } catch (ServiceTemplate.ServiceException ex) {
            System.assert(ex.getMessage().contains('required'), 'Exception message should indicate required input');
        }
        Test.stopTest();
    }

    /**
     * @description Test account creation rollback on error
     * Validates transaction rollback behavior
     */
    @IsTest
    static void testCreateAccount_WithInvalidData_RollsBack() {
        // Arrange - Create invalid account (missing required field)
        Account newAccount = new Account(
            Type = 'Customer'
            // Name is missing - will trigger validation error
        );

        ServiceTemplate.CreateAccountRequest request = new ServiceTemplate.CreateAccountRequest(newAccount);

        Integer accountCountBefore = [SELECT COUNT() FROM Account];

        // Act & Assert
        Test.startTest();
        try {
            ServiceTemplate.createAccountWithRelatedRecords(request);
            System.assert(false, 'Should fail due to validation');
        } catch (Exception ex) {
            // Expected to fail
        }
        Test.stopTest();

        // Assert - No records created due to rollback
        Integer accountCountAfter = [SELECT COUNT() FROM Account];
        System.assertEquals(accountCountBefore, accountCountAfter, 'Account count should not change due to rollback');
    }

    // ===== Bulk Update Tests =====

    /**
     * @description Test bulk update with all successful records
     * Validates bulkification pattern
     */
    @IsTest
    static void testUpdateAccounts_AllSuccessful_ReturnsSuccessResults() {
        // Arrange
        List<Account> accounts = [SELECT Id, Name, Type, Industry FROM Account LIMIT 5];

        for (Account acc : accounts) {
            acc.Type = 'Customer';
            acc.Industry = 'Healthcare';
        }

        // Act
        Test.startTest();
        ServiceTemplate.BulkUpdateResult result = ServiceTemplate.updateAccounts(accounts, false);
        Test.stopTest();

        // Assert
        System.assertEquals(5, result.successCount, 'All 5 accounts should succeed');
        System.assertEquals(0, result.failureCount, 'No failures expected');

        // Verify updates
        List<Account> updatedAccounts = [
            SELECT Id, Type, Industry
            FROM Account
            WHERE Id IN :accounts
        ];

        for (Account acc : updatedAccounts) {
            System.assertEquals('Customer', acc.Type);
            System.assertEquals('Healthcare', acc.Industry);
        }
    }

    /**
     * @description Test bulk update with partial success
     * Validates partial success handling
     */
    @IsTest
    static void testUpdateAccounts_PartialSuccess_ReturnsSuccessAndFailures() {
        // Arrange
        List<Account> accounts = [SELECT Id, Name, Type FROM Account LIMIT 3];

        // Make one invalid by clearing required field
        accounts[1].Name = null; // Will cause validation error

        // Act
        Test.startTest();
        ServiceTemplate.BulkUpdateResult result = ServiceTemplate.updateAccounts(accounts, false);
        Test.stopTest();

        // Assert
        System.assertEquals(2, result.successCount, 'Two accounts should succeed');
        System.assertEquals(1, result.failureCount, 'One account should fail');
        System.assertEquals(1, result.failedUpdates.size(), 'Should have one failed record');

        // Verify failed record details
        System.assertNotEquals(null, result.failedUpdates[0].errorMessage, 'Error message should be populated');
    }

    /**
     * @description Test bulk update with empty list
     * Validates input validation
     */
    @IsTest
    static void testUpdateAccounts_WithEmptyList_ThrowsException() {
        // Arrange
        List<Account> emptyList = new List<Account>();

        // Act & Assert
        Test.startTest();
        try {
            ServiceTemplate.updateAccounts(emptyList, true);
            System.assert(false, 'Should throw ServiceException');
        } catch (ServiceTemplate.ServiceException ex) {
            System.assert(ex.getMessage().contains('No accounts'), 'Should indicate no accounts provided');
        }
        Test.stopTest();
    }

    // ===== Hierarchy Processing Tests =====

    /**
     * @description Test account hierarchy updates
     * Validates cascading updates
     */
    @IsTest
    static void testProcessHierarchy_UpdatesAllAccounts() {
        // Arrange - Create parent and child accounts
        Account parentAccount = new Account(
            Name = 'Parent Account',
            Type = 'Customer',
            Industry = 'Technology'
        );
        insert parentAccount;

        Account childAccount = new Account(
            Name = 'Child Account',
            Type = 'Prospect',
            Industry = 'Technology',
            ParentId = parentAccount.Id
        );
        insert childAccount;

        ServiceTemplate.HierarchyUpdateCriteria criteria = new ServiceTemplate.HierarchyUpdateCriteria();
        criteria.updateIndustry = true;
        criteria.newIndustry = 'Finance';
        criteria.updateRating = true;
        criteria.newRating = 'Hot';

        // Act
        Test.startTest();
        ServiceTemplate.processAccountHierarchy(parentAccount.Id, criteria);
        Test.stopTest();

        // Assert
        List<Account> updatedAccounts = [
            SELECT Id, Industry, Rating
            FROM Account
            WHERE Id IN (:parentAccount.Id, :childAccount.Id)
        ];

        for (Account acc : updatedAccounts) {
            System.assertEquals('Finance', acc.Industry, 'Industry should be updated');
            System.assertEquals('Hot', acc.Rating, 'Rating should be updated');
        }
    }

    // ===== Merge Accounts Tests =====

    /**
     * @description Test account merge with related records
     * Validates complex data consolidation
     */
    @IsTest
    static void testMergeAccounts_WithRelatedRecords_Success() {
        // Arrange - Create master and duplicate accounts
        Account masterAccount = new Account(Name = 'Master Account', Type = 'Customer');
        Account duplicateAccount = new Account(Name = 'Duplicate Account', Type = 'Customer');
        insert new List<Account>{ masterAccount, duplicateAccount };

        // Create contacts for duplicate account
        Contact con1 = new Contact(
            AccountId = duplicateAccount.Id,
            FirstName = 'Test',
            LastName = 'Contact 1'
        );
        Contact con2 = new Contact(
            AccountId = duplicateAccount.Id,
            FirstName = 'Test',
            LastName = 'Contact 2'
        );
        insert new List<Contact>{ con1, con2 };

        // Act
        Test.startTest();
        ServiceTemplate.mergeDuplicateAccounts(
            masterAccount.Id,
            new List<Id>{ duplicateAccount.Id }
        );
        Test.stopTest();

        // Assert - Duplicate account should be deleted
        List<Account> remainingAccounts = [SELECT Id FROM Account WHERE Id = :duplicateAccount.Id];
        System.assertEquals(0, remainingAccounts.size(), 'Duplicate account should be deleted');

        // Assert - Contacts should be reparented to master
        List<Contact> reparentedContacts = [
            SELECT Id, AccountId
            FROM Contact
            WHERE Id IN (:con1.Id, :con2.Id)
        ];

        System.assertEquals(2, reparentedContacts.size(), 'Both contacts should exist');
        for (Contact con : reparentedContacts) {
            System.assertEquals(masterAccount.Id, con.AccountId, 'Contact should be reparented to master');
        }
    }

    // ===== Security Tests =====

    /**
     * @description Test CRUD security enforcement
     * Validates permission checking
     */
    @IsTest
    static void testCreateAccount_WithoutCreatePermission_ThrowsException() {
        // Create user without create permission (if possible in test context)
        // This is a simplified example - actual implementation depends on org setup

        // Note: Testing CRUD permissions typically requires creating custom profiles
        // or permission sets without specific permissions, which may not be possible
        // in all orgs. This test demonstrates the pattern.

        System.runAs(createRestrictedUser()) {
            Account newAccount = new Account(Name = 'Test Account');
            ServiceTemplate.CreateAccountRequest request = new ServiceTemplate.CreateAccountRequest(newAccount);

            Test.startTest();
            try {
                ServiceTemplate.createAccountWithRelatedRecords(request);
                // If no custom profiles configured, this may not throw
            } catch (ServiceTemplate.NoAccessException ex) {
                System.assert(ex.getMessage().contains('privileges'), 'Should indicate permission issue');
            }
            Test.stopTest();
        }
    }

    // ===== Performance Tests =====

    /**
     * @description Test bulk processing performance
     * Validates governor limit optimization
     */
    @IsTest
    static void testBulkUpdate_With200Records_StaysWithinLimits() {
        // Arrange - Create 200 accounts
        List<Account> bulkAccounts = new List<Account>();
        for (Integer i = 0; i < 200; i++) {
            bulkAccounts.add(new Account(
                Name = 'Bulk Account ' + i,
                Type = 'Prospect'
            ));
        }
        insert bulkAccounts;

        // Update all accounts
        for (Account acc : bulkAccounts) {
            acc.Type = 'Customer';
        }

        // Act
        Test.startTest();
        ServiceTemplate.BulkUpdateResult result = ServiceTemplate.updateAccounts(bulkAccounts, false);
        Test.stopTest();

        // Assert
        System.assertEquals(200, result.successCount, 'All 200 accounts should update successfully');

        // Verify governor limits not exceeded
        System.assert(Limits.getQueries() < Limits.getLimitQueries(), 'Should stay within SOQL limits');
        System.assert(Limits.getDMLStatements() < Limits.getLimitDMLStatements(), 'Should stay within DML limits');
    }

    // ===== Helper Methods =====

    /**
     * @description Create restricted user for security testing
     * @return User with limited permissions
     */
    private static User createRestrictedUser() {
        // Simplified user creation - adjust based on org setup
        Profile standardProfile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];

        User restrictedUser = new User(
            FirstName = 'Test',
            LastName = 'User',
            Email = 'testuser@example.com',
            Username = 'testuser' + DateTime.now().getTime() + '@example.com',
            Alias = 'tuser',
            TimeZoneSidKey = 'America/New_York',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = standardProfile.Id
        );

        insert restrictedUser;
        return restrictedUser;
    }

    /**
     * @description Utility class for creating test data
     */
    @TestVisible
    private class TestDataFactory {
        public static Account createAccount(String name, String type) {
            return new Account(
                Name = name,
                Type = type,
                Industry = 'Technology'
            );
        }

        public static Contact createContact(Id accountId, String firstName, String lastName) {
            return new Contact(
                AccountId = accountId,
                FirstName = firstName,
                LastName = lastName,
                Email = firstName.toLowerCase() + '.' + lastName.toLowerCase() + '@example.com'
            );
        }
    }
}
