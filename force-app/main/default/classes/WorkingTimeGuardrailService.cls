public with sharing class WorkingTimeGuardrailService {

    private static final Decimal WEEKLY_HOURS_THRESHOLD = 48;

    public class GuardrailResult {
        @AuraEnabled public Boolean flagged { get; set; }
        @AuraEnabled public Decimal combinedHours { get; set; }
        @AuraEnabled public String message { get; set; }

        public GuardrailResult(Boolean flagged, Decimal combinedHours, String message) {
            this.flagged = flagged;
            this.combinedHours = combinedHours;
            this.message = message;
        }
    }

    @AuraEnabled(cacheable=true)
    public static GuardrailResult checkForContact(Id contactId) {
        Contact volunteer = [
            SELECT Current_Weekly_Work_Hours__c, Max_Volunteer_Hours_Per_Week__c,
                   Current_Employment_Status__c
            FROM Contact
            WHERE Id = :contactId
            WITH USER_MODE
            LIMIT 1
        ];
        return evaluate(volunteer);
    }

    public static GuardrailResult evaluate(Contact volunteer) {
        Decimal paidHours = volunteer.Current_Weekly_Work_Hours__c == null
            ? 0 : volunteer.Current_Weekly_Work_Hours__c;
        Decimal volunteerHours = volunteer.Max_Volunteer_Hours_Per_Week__c == null
            ? 0 : volunteer.Max_Volunteer_Hours_Per_Week__c;
        Decimal combined = paidHours + volunteerHours;

        if (combined > WEEKLY_HOURS_THRESHOLD) {
            return new GuardrailResult(true, combined,
                'Combined paid work (' + paidHours + ' hrs) and volunteering (' +
                volunteerHours + ' hrs) = ' + combined + ' hrs per week. ' +
                'This exceeds the 48-hour Working Time Regulations guideline. ' +
                'Please review with this volunteer before scheduling.');
        }
        return new GuardrailResult(false, combined, null);
    }

    @AuraEnabled(cacheable=true)
    public static List<Map<String, Object>> getFlaggedVolunteers() {
        List<Map<String, Object>> flagged = new List<Map<String, Object>>();
        for (Contact c : [
            SELECT Id, FirstName, LastName, Email,
                   Current_Weekly_Work_Hours__c, Max_Volunteer_Hours_Per_Week__c
            FROM Contact
            WHERE Current_Weekly_Work_Hours__c != null
              AND Max_Volunteer_Hours_Per_Week__c != null
            WITH USER_MODE
        ]) {
            GuardrailResult r = evaluate(c);
            if (r.flagged) {
                flagged.add(new Map<String, Object>{
                    'id' => c.Id,
                    'name' => c.FirstName + ' ' + c.LastName,
                    'email' => c.Email,
                    'combinedHours' => r.combinedHours,
                    'message' => r.message
                });
            }
        }
        return flagged;
    }
}
