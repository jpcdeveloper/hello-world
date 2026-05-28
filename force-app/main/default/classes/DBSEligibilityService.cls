public with sharing class DBSEligibilityService {

    private static final Map<String, Integer> LEVEL_ORDER = new Map<String, Integer>{
        'None' => 0,
        'Basic' => 1,
        'Standard' => 2,
        'Enhanced' => 3,
        'Enhanced + Barred List' => 4
    };

    public class EligibilityResult {
        @AuraEnabled public Boolean eligible { get; set; }
        @AuraEnabled public String message { get; set; }

        public EligibilityResult(Boolean eligible, String message) {
            this.eligible = eligible;
            this.message = message;
        }
    }

    public static EligibilityResult checkEligibility(Contact volunteer, Volunteer_Shift__c shift) {
        String requiredLevel = shift.Required_DBS_Level__c == null ? 'None' : shift.Required_DBS_Level__c;

        if (requiredLevel == 'None') {
            return new EligibilityResult(true, null);
        }

        if (!volunteer.DBS_Verified__c) {
            return new EligibilityResult(false,
                'Your DBS certificate has not yet been verified by staff. ' +
                'Please contact us to arrange verification.');
        }

        if (volunteer.DBS_Expiry_Date__c == null || volunteer.DBS_Expiry_Date__c < Date.today()) {
            return new EligibilityResult(false,
                'Your DBS check has expired. ' +
                'Please renew your DBS certificate before signing up for this shift.');
        }

        String heldLevel = volunteer.DBS_Level_Held__c == null ? 'None' : volunteer.DBS_Level_Held__c;
        Integer heldOrder = LEVEL_ORDER.containsKey(heldLevel) ? LEVEL_ORDER.get(heldLevel) : 0;
        Integer requiredOrder = LEVEL_ORDER.containsKey(requiredLevel) ? LEVEL_ORDER.get(requiredLevel) : 0;

        if (heldOrder < requiredOrder) {
            return new EligibilityResult(false,
                'This shift requires a ' + requiredLevel + ' DBS check. ' +
                'You currently hold: ' + heldLevel + '. ' +
                'Contact us to find out how to upgrade your DBS level — ' +
                'you can still view and bookmark this shift.');
        }

        return new EligibilityResult(true, null);
    }

    @AuraEnabled(cacheable=true)
    public static EligibilityResult checkEligibilityById(Id contactId, Id shiftId) {
        Contact volunteer = [
            SELECT DBS_Level_Held__c, DBS_Expiry_Date__c, DBS_Verified__c
            FROM Contact
            WHERE Id = :contactId
            WITH USER_MODE
            LIMIT 1
        ];
        Volunteer_Shift__c shift = [
            SELECT Required_DBS_Level__c
            FROM Volunteer_Shift__c
            WHERE Id = :shiftId
            WITH USER_MODE
            LIMIT 1
        ];
        return checkEligibility(volunteer, shift);
    }

    public static Integer levelOrder(String level) {
        String key = level == null ? 'None' : level;
        return LEVEL_ORDER.containsKey(key) ? LEVEL_ORDER.get(key) : 0;
    }
}
