/**
 * @description Service class for Account business logic.
 *              Follows the handler pattern with bulkification and governor limit awareness.
 * @author      CopadoAI Example
 */
public with sharing class AccountService

    // ─── Constants ────────────────────────────────────────────────────────────

    {private static final String DEFAULT_ACCOUNT_TYPE = 'Prospect';
    private static final String ACTIVE_STATUS        = 'Active';

    // ─── Public Service Methods ───────────────────────────────────────────────

    /**
     * @description Sets default field values on new Accounts before insert.
     *              Designed to be called from AccountTriggerHandler (before insert).
     * @param newAccounts List of new Account records from Trigger.new
     */
    public static void setDefaults(List<Account> newAccounts) {
        for (Account acc : newAccounts) {
            if (String.isBlank(acc.Type)) {
                acc.Type = DEFAULT_ACCOUNT_TYPE;
            }
            if (acc.Rating == null) {
                acc.Rating = 'Warm';
            }
        }
    }

    /**
     * @description Validates required business rules on Accounts.
     *              Adds field-level errors so they surface cleanly in the UI.
     * @param newAccounts List of Account records to validate
     */
    public static void validateAccounts(List<Account> newAccounts) {
        for (Account acc : newAccounts) {
            if (String.isBlank(acc.Phone) && String.isBlank(acc.Website)) {
                acc.addError('An Account must have at least a Phone or a Website.');
            }
        }
    }

    /**
     * @description Syncs the Account's active status based on related Opportunities.
     *              Bulkified — single SOQL query for all accounts.
     * @param accountIds Set of Account IDs to evaluate
     */
    public static void syncActiveStatus(Set<Id> accountIds) {
        if (accountIds == null || accountIds.isEmpty()) return;

        // Single query — no SOQL in loop
        Map<Id, Account> accountsWithOpps = new Map<Id, Account>([
            SELECT Id,
                   (SELECT Id, StageName
                    FROM Opportunities
                    WHERE IsClosed = false
                    LIMIT 1)
            FROM Account
            WHERE Id IN :accountIds
        ]);

        List<Account> toUpdate = new List<Account>();

        for (Account acc : accountsWithOpps.values()) {
            String newStatus = acc.Opportunities.isEmpty() ? 'Inactive' : ACTIVE_STATUS;
            toUpdate.add(new Account(
                Id                    = acc.Id,
                AccountSource         = newStatus   // Replace with your custom field
            ));
        }

        if (!toUpdate.isEmpty()) {
            update toUpdate;
        }
    }

    /**
     * @description Retrieves Accounts by a set of IDs with commonly needed fields.
     *              Centralises field selection to avoid SELECT * anti-pattern.
     * @param accountIds Set of Account IDs to fetch
     * @return Map of Account ID to Account record
     */
    public static Map<Id, Account> getAccountsById(Set<Id> accountIds) {
        if (accountIds == null || accountIds.isEmpty()) {
            return new Map<Id, Account>();
        }

        return new Map<Id, Account>([
            SELECT Id, Name, Type, Phone, Website, Rating,
                   OwnerId, BillingCountry, Industry
            FROM Account
            WHERE Id IN :accountIds
        ]);
    }
}