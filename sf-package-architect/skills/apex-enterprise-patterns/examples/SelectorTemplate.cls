/**
 * @description Template for Selector pattern implementation
 * Encapsulates all SOQL queries for a single SObject type
 * Enforces security and provides bulkified query methods
 */
public with sharing class SelectorTemplate {

    // Define commonly used field sets
    private static final List<String> BASE_FIELDS = new List<String>{
        'Id', 'Name', 'CreatedDate', 'LastModifiedDate'
    };

    /**
     * @description Select records by Id
     * @param recordIds Set of record Ids to query
     * @return List of records matching the Ids
     */
    public List<Account> selectById(Set<Id> recordIds) {
        if (recordIds == null || recordIds.isEmpty()) {
            return new List<Account>();
        }

        return [
            SELECT Id, Name, Type, Industry, Phone, Website,
                   OwnerId, Owner.Name, Owner.Email,
                   CreatedDate, LastModifiedDate
            FROM Account
            WHERE Id IN :recordIds
            WITH SECURITY_ENFORCED
            ORDER BY Name
        ];
    }

    /**
     * @description Select records by external field with limit
     * @param externalIds Set of external identifiers
     * @param limitCount Maximum number of records to return
     * @return List of matching records
     */
    public List<Account> selectByExternalId(Set<String> externalIds, Integer limitCount) {
        if (externalIds == null || externalIds.isEmpty()) {
            return new List<Account>();
        }

        Integer queryLimit = (limitCount != null && limitCount > 0) ? limitCount : 200;

        return [
            SELECT Id, Name, External_Id__c, Type, Industry
            FROM Account
            WHERE External_Id__c IN :externalIds
            WITH SECURITY_ENFORCED
            ORDER BY CreatedDate DESC
            LIMIT :queryLimit
        ];
    }

    /**
     * @description Select records with related children
     * @param parentIds Set of parent record Ids
     * @return List of parent records with child relationships
     */
    public List<Account> selectWithContacts(Set<Id> parentIds) {
        if (parentIds == null || parentIds.isEmpty()) {
            return new List<Account>();
        }

        return [
            SELECT Id, Name, Type, Industry,
                   (SELECT Id, FirstName, LastName, Email, Phone
                    FROM Contacts
                    WHERE IsActive__c = true
                    ORDER BY LastName)
            FROM Account
            WHERE Id IN :parentIds
            WITH SECURITY_ENFORCED
        ];
    }

    /**
     * @description Select records modified within date range
     * @param startDate Beginning of date range
     * @param endDate End of date range
     * @return List of recently modified records
     */
    public List<Account> selectRecentlyModified(DateTime startDate, DateTime endDate) {
        if (startDate == null || endDate == null) {
            throw new IllegalArgumentException('Start and end dates are required');
        }

        return [
            SELECT Id, Name, LastModifiedDate, LastModifiedBy.Name
            FROM Account
            WHERE LastModifiedDate >= :startDate
              AND LastModifiedDate <= :endDate
            WITH SECURITY_ENFORCED
            ORDER BY LastModifiedDate DESC
            LIMIT 1000
        ];
    }

    /**
     * @description Select single record by Id (returns null if not found)
     * @param recordId Single record Id
     * @return Account record or null
     */
    public Account selectSingleById(Id recordId) {
        if (recordId == null) {
            return null;
        }

        List<Account> results = [
            SELECT Id, Name, Type, Industry, OwnerId
            FROM Account
            WHERE Id = :recordId
            WITH SECURITY_ENFORCED
            LIMIT 1
        ];

        return results.isEmpty() ? null : results[0];
    }

    /**
     * @description Select records by custom criteria with dynamic filtering
     * Demonstrates parameter object pattern for complex queries
     * @param criteria Query criteria wrapper
     * @return List of matching records
     */
    public List<Account> selectByCriteria(SearchCriteria criteria) {
        if (criteria == null) {
            throw new IllegalArgumentException('Search criteria required');
        }

        String query = 'SELECT Id, Name, Type, Industry, AnnualRevenue ' +
                       'FROM Account ' +
                       'WHERE Id != null ';

        if (String.isNotBlank(criteria.accountType)) {
            query += 'AND Type = :criteria.accountType ';
        }

        if (String.isNotBlank(criteria.industry)) {
            query += 'AND Industry = :criteria.industry ';
        }

        if (criteria.minRevenue != null) {
            query += 'AND AnnualRevenue >= :criteria.minRevenue ';
        }

        query += 'WITH SECURITY_ENFORCED ORDER BY Name LIMIT :criteria.limitCount';

        return Database.query(query);
    }

    /**
     * @description Search criteria wrapper for dynamic queries
     */
    public class SearchCriteria {
        public String accountType { get; set; }
        public String industry { get; set; }
        public Decimal minRevenue { get; set; }
        public Integer limitCount { get; set; }

        public SearchCriteria() {
            this.limitCount = 200; // Default limit
        }
    }
}
