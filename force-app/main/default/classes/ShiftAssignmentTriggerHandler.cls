public with sharing class ShiftAssignmentTriggerHandler {

    public static void handleBeforeInsert(List<Shift_Assignment__c> newAssignments) {
        Set<Id> shiftIds = new Set<Id>();
        Set<Id> contactIds = new Set<Id>();

        for (Shift_Assignment__c sa : newAssignments) {
            if (sa.Volunteer_Shift__c != null) shiftIds.add(sa.Volunteer_Shift__c);
            if (sa.Contact__c != null) contactIds.add(sa.Contact__c);
        }

        Map<Id, Volunteer_Shift__c> shiftMap = buildShiftMap(shiftIds);
        Map<Id, Contact> contactMap = buildContactMap(contactIds);

        for (Shift_Assignment__c sa : newAssignments) {
            Volunteer_Shift__c shift = shiftMap.get(sa.Volunteer_Shift__c);
            Contact volunteer = contactMap.get(sa.Contact__c);

            if (shift == null || volunteer == null) continue;

            if (shift.Status__c == 'Cancelled') {
                sa.addError('This shift has been cancelled.');
                continue;
            }

            Integer confirmed = shift.Shift_Assignments__r != null
                ? shift.Shift_Assignments__r.size() : 0;

            if (shift.Capacity__c != null && confirmed >= (Integer) shift.Capacity__c) {
                sa.addError(
                    'This shift is currently full. Please check back later ' +
                    'or contact staff about the waiting list.');
                continue;
            }

            DBSEligibilityService.EligibilityResult result =
                DBSEligibilityService.checkEligibility(volunteer, shift);

            if (!result.eligible) {
                sa.addError(result.message);
            }
        }
    }

    public static void handleAfterInsert(List<Shift_Assignment__c> newAssignments) {
        Set<Id> shiftIds = collectShiftIds(newAssignments);
        recalculateShiftStatus(shiftIds);
    }

    public static void handleAfterUpdate(
        List<Shift_Assignment__c> newAssignments,
        Map<Id, Shift_Assignment__c> oldMap
    ) {
        Set<Id> shiftIds = new Set<Id>();
        for (Shift_Assignment__c sa : newAssignments) {
            if (sa.Status__c != oldMap.get(sa.Id).Status__c) {
                shiftIds.add(sa.Volunteer_Shift__c);
            }
        }
        if (!shiftIds.isEmpty()) recalculateShiftStatus(shiftIds);
    }

    public static void handleAfterDelete(List<Shift_Assignment__c> oldAssignments) {
        Set<Id> shiftIds = collectShiftIds(oldAssignments);
        recalculateShiftStatus(shiftIds);
    }

    private static Map<Id, Volunteer_Shift__c> buildShiftMap(Set<Id> shiftIds) {
        return new Map<Id, Volunteer_Shift__c>([
            SELECT Id, Required_DBS_Level__c, Capacity__c, Status__c,
                (SELECT Id FROM Shift_Assignments__r WHERE Status__c = 'Confirmed')
            FROM Volunteer_Shift__c
            WHERE Id IN :shiftIds
            WITH USER_MODE
        ]);
    }

    private static Map<Id, Contact> buildContactMap(Set<Id> contactIds) {
        return new Map<Id, Contact>([
            SELECT Id, DBS_Level_Held__c, DBS_Expiry_Date__c, DBS_Verified__c
            FROM Contact
            WHERE Id IN :contactIds
            WITH USER_MODE
        ]);
    }

    private static Set<Id> collectShiftIds(List<Shift_Assignment__c> assignments) {
        Set<Id> ids = new Set<Id>();
        for (Shift_Assignment__c sa : assignments) {
            if (sa.Volunteer_Shift__c != null) ids.add(sa.Volunteer_Shift__c);
        }
        return ids;
    }

    private static void recalculateShiftStatus(Set<Id> shiftIds) {
        List<Volunteer_Shift__c> toUpdate = new List<Volunteer_Shift__c>();

        for (Volunteer_Shift__c shift : [
            SELECT Id, Capacity__c, Status__c,
                (SELECT Id FROM Shift_Assignments__r WHERE Status__c = 'Confirmed')
            FROM Volunteer_Shift__c
            WHERE Id IN :shiftIds AND Status__c != 'Cancelled'
            WITH USER_MODE
        ]) {
            Integer confirmed = shift.Shift_Assignments__r != null
                ? shift.Shift_Assignments__r.size() : 0;
            String target = (shift.Capacity__c != null && confirmed >= (Integer) shift.Capacity__c)
                ? 'Full' : 'Open';

            if (shift.Status__c != target) {
                toUpdate.add(new Volunteer_Shift__c(Id = shift.Id, Status__c = target));
            }
        }

        if (!toUpdate.isEmpty()) {
            update as user toUpdate;
        }
    }
}
