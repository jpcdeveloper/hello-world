public with sharing class CoverSearchService {

    public class CoverCandidate {
        @AuraEnabled public Id contactId { get; set; }
        @AuraEnabled public String name { get; set; }
        @AuraEnabled public String email { get; set; }
        @AuraEnabled public String phone { get; set; }
        @AuraEnabled public String dbsLevel { get; set; }
        @AuraEnabled public Boolean skillsMatch { get; set; }
        @AuraEnabled public List<String> matchedSkills { get; set; }
        @AuraEnabled public List<String> missingSkills { get; set; }
    }

    @AuraEnabled(cacheable=true)
    public static List<CoverCandidate> findCoverCandidates(Id shiftId) {
        Volunteer_Shift__c shift = [
            SELECT Id, Date__c, Required_DBS_Level__c,
                (SELECT Skill__c, Skill__r.Name FROM Shift_Required_Skills__r)
            FROM Volunteer_Shift__c
            WHERE Id = :shiftId
            WITH USER_MODE
            LIMIT 1
        ];

        Date shiftDate = shift.Date__c;
        String requiredLevel = shift.Required_DBS_Level__c == null
            ? 'None' : shift.Required_DBS_Level__c;
        Integer requiredOrder = DBSEligibilityService.levelOrder(requiredLevel);

        Set<Id> requiredSkillIds = new Set<Id>();
        Map<Id, String> requiredSkillNames = new Map<Id, String>();
        if (shift.Shift_Required_Skills__r != null) {
            for (Shift_Required_Skill__c srs : shift.Shift_Required_Skills__r) {
                requiredSkillIds.add(srs.Skill__c);
                requiredSkillNames.put(srs.Skill__c, srs.Skill__r.Name);
            }
        }

        Set<Id> unavailableContactIds = getUnavailableContactIds(shiftDate);

        Set<Id> availableContactIds = getAvailableContactIds(shiftDate, unavailableContactIds);

        Map<Id, List<Id>> contactSkillMap = buildContactSkillMap(availableContactIds);

        List<Contact> candidates = [
            SELECT Id, FirstName, LastName, Email, Phone,
                   DBS_Level_Held__c, DBS_Expiry_Date__c, DBS_Verified__c
            FROM Contact
            WHERE Id IN :availableContactIds
              AND DBS_Verified__c = true
              AND DBS_Expiry_Date__c >= :Date.today()
            WITH USER_MODE
            ORDER BY LastName, FirstName
        ];

        List<CoverCandidate> results = new List<CoverCandidate>();

        for (Contact c : candidates) {
            Integer heldOrder = DBSEligibilityService.levelOrder(c.DBS_Level_Held__c);
            if (heldOrder < requiredOrder) continue;

            CoverCandidate cc = new CoverCandidate();
            cc.contactId = c.Id;
            cc.name = c.FirstName + ' ' + c.LastName;
            cc.email = c.Email;
            cc.phone = c.Phone;
            cc.dbsLevel = c.DBS_Level_Held__c;
            cc.matchedSkills = new List<String>();
            cc.missingSkills = new List<String>();

            List<Id> heldSkillIds = contactSkillMap.containsKey(c.Id)
                ? contactSkillMap.get(c.Id) : new List<Id>();

            for (Id skillId : requiredSkillIds) {
                if (heldSkillIds.contains(skillId)) {
                    cc.matchedSkills.add(requiredSkillNames.get(skillId));
                } else {
                    cc.missingSkills.add(requiredSkillNames.get(skillId));
                }
            }

            cc.skillsMatch = cc.missingSkills.isEmpty();
            results.add(cc);
        }

        return results;
    }

    private static Set<Id> getUnavailableContactIds(Date shiftDate) {
        Set<Id> ids = new Set<Id>();
        for (Unavailability__c u : [
            SELECT Contact__c
            FROM Unavailability__c
            WHERE Start_Date__c <= :shiftDate AND End_Date__c >= :shiftDate
            WITH USER_MODE
        ]) {
            ids.add(u.Contact__c);
        }
        return ids;
    }

    private static Set<Id> getAvailableContactIds(Date shiftDate, Set<Id> unavailableIds) {
        String dayName = getDayName(shiftDate);
        Set<Id> available = new Set<Id>();
        for (Availability__c a : [
            SELECT Contact__c
            FROM Availability__c
            WHERE Day_of_Week__c = :dayName
              AND Contact__c NOT IN :unavailableIds
            WITH USER_MODE
        ]) {
            available.add(a.Contact__c);
        }
        return available;
    }

    private static Map<Id, List<Id>> buildContactSkillMap(Set<Id> contactIds) {
        Map<Id, List<Id>> result = new Map<Id, List<Id>>();
        for (Volunteer_Skill__c vs : [
            SELECT Contact__c, Skill__c
            FROM Volunteer_Skill__c
            WHERE Contact__c IN :contactIds
            WITH USER_MODE
        ]) {
            if (!result.containsKey(vs.Contact__c)) {
                result.put(vs.Contact__c, new List<Id>());
            }
            result.get(vs.Contact__c).add(vs.Skill__c);
        }
        return result;
    }

    private static String getDayName(Date d) {
        DateTime dt = DateTime.newInstance(d, Time.newInstance(0, 0, 0, 0));
        return dt.format('EEEE');
    }
}
