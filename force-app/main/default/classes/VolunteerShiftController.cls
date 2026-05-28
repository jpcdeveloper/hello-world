public with sharing class VolunteerShiftController {

    public class ShiftRecord {
        @AuraEnabled public Id id { get; set; }
        @AuraEnabled public Id assignmentId { get; set; }
        @AuraEnabled public String name { get; set; }
        @AuraEnabled public Date shiftDate { get; set; }
        @AuraEnabled public DateTime startTime { get; set; }
        @AuraEnabled public DateTime endTime { get; set; }
        @AuraEnabled public String location { get; set; }
        @AuraEnabled public Integer capacity { get; set; }
        @AuraEnabled public Integer confirmedCount { get; set; }
        @AuraEnabled public String requiredDbsLevel { get; set; }
        @AuraEnabled public String status { get; set; }
        @AuraEnabled public String description { get; set; }
        @AuraEnabled public Boolean dbsEligible { get; set; }
        @AuraEnabled public String dbsMessage { get; set; }
        @AuraEnabled public Boolean alreadySignedUp { get; set; }
        @AuraEnabled public Decimal hoursLogged { get; set; }
    }

    @AuraEnabled(cacheable=true)
    public static List<ShiftRecord> getPublishedShifts(String locationFilter) {
        List<Volunteer_Shift__c> shifts;

        if (String.isNotBlank(locationFilter)) {
            shifts = [
                SELECT Id, Name, Date__c, Start_Time__c, End_Time__c, Location__c,
                       Capacity__c, Status__c, Required_DBS_Level__c, Description__c,
                       (SELECT Id FROM Shift_Assignments__r WHERE Status__c = 'Confirmed')
                FROM Volunteer_Shift__c
                WHERE Published_To_Portal__c = true
                  AND Status__c != 'Cancelled'
                  AND Location__c = :locationFilter
                WITH USER_MODE
                ORDER BY Date__c ASC, Start_Time__c ASC
            ];
        } else {
            shifts = [
                SELECT Id, Name, Date__c, Start_Time__c, End_Time__c, Location__c,
                       Capacity__c, Status__c, Required_DBS_Level__c, Description__c,
                       (SELECT Id FROM Shift_Assignments__r WHERE Status__c = 'Confirmed')
                FROM Volunteer_Shift__c
                WHERE Published_To_Portal__c = true AND Status__c != 'Cancelled'
                WITH USER_MODE
                ORDER BY Date__c ASC, Start_Time__c ASC
            ];
        }

        List<ShiftRecord> records = new List<ShiftRecord>();
        for (Volunteer_Shift__c s : shifts) {
            records.add(mapShift(s));
        }
        return records;
    }

    @AuraEnabled(cacheable=true)
    public static List<String> getDistinctLocations() {
        Set<String> locations = new Set<String>();
        for (Volunteer_Shift__c s : [
            SELECT Location__c
            FROM Volunteer_Shift__c
            WHERE Published_To_Portal__c = true AND Location__c != null
            WITH USER_MODE
        ]) {
            locations.add(s.Location__c);
        }
        List<String> sorted = new List<String>(locations);
        sorted.sort();
        return sorted;
    }

    @AuraEnabled(cacheable=true)
    public static ShiftRecord getShiftDetails(Id shiftId, Id contactId) {
        Volunteer_Shift__c s = [
            SELECT Id, Name, Date__c, Start_Time__c, End_Time__c, Location__c,
                   Capacity__c, Status__c, Required_DBS_Level__c, Description__c,
                   (SELECT Id, Contact__c FROM Shift_Assignments__r WHERE Status__c = 'Confirmed')
            FROM Volunteer_Shift__c
            WHERE Id = :shiftId
            WITH USER_MODE
            LIMIT 1
        ];

        ShiftRecord rec = mapShift(s);

        if (contactId != null) {
            Contact volunteer = [
                SELECT DBS_Level_Held__c, DBS_Expiry_Date__c, DBS_Verified__c
                FROM Contact
                WHERE Id = :contactId
                WITH USER_MODE
                LIMIT 1
            ];
            DBSEligibilityService.EligibilityResult er =
                DBSEligibilityService.checkEligibility(volunteer, s);
            rec.dbsEligible = er.eligible;
            rec.dbsMessage = er.message;

            for (Shift_Assignment__c sa : s.Shift_Assignments__r) {
                if (sa.Contact__c == contactId) {
                    rec.alreadySignedUp = true;
                    break;
                }
            }
        }

        return rec;
    }

    @AuraEnabled
    public static Id signUpForShift(Id shiftId, Id contactId) {
        Shift_Assignment__c sa = new Shift_Assignment__c(
            Volunteer_Shift__c = shiftId,
            Contact__c = contactId,
            Status__c = 'Confirmed'
        );
        insert as user sa;
        return sa.Id;
    }

    @AuraEnabled
    public static void cancelShiftSignUp(Id assignmentId) {
        Shift_Assignment__c sa = [
            SELECT Id, Status__c
            FROM Shift_Assignment__c
            WHERE Id = :assignmentId
            WITH USER_MODE
            LIMIT 1
        ];
        sa.Status__c = 'Cancelled';
        update as user sa;
    }

    @AuraEnabled(cacheable=true)
    public static List<ShiftRecord> getMyShifts(Id contactId) {
        List<Shift_Assignment__c> assignments = [
            SELECT Id, Status__c, Hours_Logged__c,
                   Volunteer_Shift__c, Volunteer_Shift__r.Name,
                   Volunteer_Shift__r.Date__c, Volunteer_Shift__r.Start_Time__c,
                   Volunteer_Shift__r.End_Time__c, Volunteer_Shift__r.Location__c,
                   Volunteer_Shift__r.Status__c
            FROM Shift_Assignment__c
            WHERE Contact__c = :contactId AND Status__c != 'Cancelled'
            WITH USER_MODE
            ORDER BY Volunteer_Shift__r.Date__c ASC
        ];

        List<ShiftRecord> records = new List<ShiftRecord>();
        for (Shift_Assignment__c sa : assignments) {
            ShiftRecord rec = new ShiftRecord();
            rec.id = sa.Volunteer_Shift__c;
            rec.assignmentId = sa.Id;
            rec.name = sa.Volunteer_Shift__r.Name;
            rec.shiftDate = sa.Volunteer_Shift__r.Date__c;
            rec.startTime = sa.Volunteer_Shift__r.Start_Time__c;
            rec.endTime = sa.Volunteer_Shift__r.End_Time__c;
            rec.location = sa.Volunteer_Shift__r.Location__c;
            rec.status = sa.Status__c;
            rec.hoursLogged = sa.Hours_Logged__c;
            records.add(rec);
        }
        return records;
    }

    @AuraEnabled
    public static void logHours(Id assignmentId, Decimal hours) {
        Shift_Assignment__c sa = new Shift_Assignment__c(
            Id = assignmentId,
            Hours_Logged__c = hours,
            Status__c = 'Attended'
        );
        update as user sa;
    }

    private static ShiftRecord mapShift(Volunteer_Shift__c s) {
        ShiftRecord rec = new ShiftRecord();
        rec.id = s.Id;
        rec.name = s.Name;
        rec.shiftDate = s.Date__c;
        rec.startTime = s.Start_Time__c;
        rec.endTime = s.End_Time__c;
        rec.location = s.Location__c;
        rec.capacity = s.Capacity__c != null ? (Integer) s.Capacity__c : null;
        rec.confirmedCount = s.Shift_Assignments__r != null ? s.Shift_Assignments__r.size() : 0;
        rec.requiredDbsLevel = s.Required_DBS_Level__c;
        rec.status = s.Status__c;
        rec.description = s.Description__c;
        rec.dbsEligible = true;
        rec.alreadySignedUp = false;
        return rec;
    }
}
