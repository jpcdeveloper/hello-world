public with sharing class VolunteerProfileController {

    public class ProfileData {
        @AuraEnabled public Contact contact { get; set; }
        @AuraEnabled public List<Availability__c> availabilities { get; set; }
        @AuraEnabled public List<Unavailability__c> unavailabilities { get; set; }
        @AuraEnabled public List<Volunteer_Skill__c> volunteerSkills { get; set; }
    }

    @AuraEnabled(cacheable=true)
    public static ProfileData getProfile(Id contactId) {
        ProfileData pd = new ProfileData();

        pd.contact = [
            SELECT Id, FirstName, LastName, Email, Phone,
                   DBS_Level_Held__c, DBS_Expiry_Date__c, DBS_Verified__c,
                   Max_Volunteer_Hours_Per_Week__c, Email_Opt_In__c,
                   Current_Employment_Status__c, Current_Weekly_Work_Hours__c
            FROM Contact
            WHERE Id = :contactId
            WITH USER_MODE
            LIMIT 1
        ];

        pd.availabilities = [
            SELECT Id, Day_of_Week__c, Start_Time__c, End_Time__c
            FROM Availability__c
            WHERE Contact__c = :contactId
            WITH USER_MODE
            ORDER BY Day_of_Week__c
        ];

        pd.unavailabilities = [
            SELECT Id, Start_Date__c, End_Date__c, Reason__c
            FROM Unavailability__c
            WHERE Contact__c = :contactId AND End_Date__c >= TODAY
            WITH USER_MODE
            ORDER BY Start_Date__c
        ];

        pd.volunteerSkills = [
            SELECT Id, Skill__c, Skill__r.Name
            FROM Volunteer_Skill__c
            WHERE Contact__c = :contactId
            WITH USER_MODE
        ];

        return pd;
    }

    @AuraEnabled
    public static Id saveAvailability(Id contactId, String dayOfWeek,
            DateTime startTime, DateTime endTime) {
        Availability__c a = new Availability__c(
            Contact__c = contactId,
            Day_of_Week__c = dayOfWeek,
            Start_Time__c = startTime,
            End_Time__c = endTime
        );
        insert as user a;
        return a.Id;
    }

    @AuraEnabled
    public static void deleteAvailability(Id availabilityId) {
        delete as user new Availability__c(Id = availabilityId);
    }

    @AuraEnabled
    public static Id saveUnavailability(Id contactId, Date startDate,
            Date endDate, String reason) {
        Unavailability__c u = new Unavailability__c(
            Contact__c = contactId,
            Start_Date__c = startDate,
            End_Date__c = endDate,
            Reason__c = reason
        );
        insert as user u;
        return u.Id;
    }

    @AuraEnabled
    public static void deleteUnavailability(Id unavailabilityId) {
        delete as user new Unavailability__c(Id = unavailabilityId);
    }
}
