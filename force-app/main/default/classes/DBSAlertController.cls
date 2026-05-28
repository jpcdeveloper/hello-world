public with sharing class DBSAlertController {

    @AuraEnabled(cacheable=true)
    public static List<Map<String, Object>> getDbsExpiryAlerts() {
        Date today = Date.today();
        Date threshold = today.addDays(60);

        List<Map<String, Object>> alerts = new List<Map<String, Object>>();

        for (Contact c : [
            SELECT Id, FirstName, LastName, Email,
                   DBS_Level_Held__c, DBS_Expiry_Date__c
            FROM Contact
            WHERE DBS_Expiry_Date__c != null
              AND DBS_Expiry_Date__c <= :threshold
              AND DBS_Level_Held__c != 'None'
              AND DBS_Level_Held__c != null
            WITH USER_MODE
            ORDER BY DBS_Expiry_Date__c ASC
        ]) {
            Integer daysUntil = today.daysBetween(c.DBS_Expiry_Date__c);
            alerts.add(new Map<String, Object>{
                'id' => c.Id,
                'name' => c.FirstName + ' ' + c.LastName,
                'email' => c.Email,
                'dbsLevel' => c.DBS_Level_Held__c,
                'expiryDate' => c.DBS_Expiry_Date__c,
                'daysUntilExpiry' => daysUntil
            });
        }
        return alerts;
    }
}
