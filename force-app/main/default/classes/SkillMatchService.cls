public with sharing class SkillMatchService {

    public class SkillFlag {
        @AuraEnabled public Id skillId { get; set; }
        @AuraEnabled public String skillName { get; set; }
        @AuraEnabled public Boolean held { get; set; }
    }

    public class ShiftSkillSummary {
        @AuraEnabled public Boolean hasSkillFlags { get; set; }
        @AuraEnabled public List<SkillFlag> skills { get; set; }

        public ShiftSkillSummary() {
            this.skills = new List<SkillFlag>();
            this.hasSkillFlags = false;
        }
    }

    @AuraEnabled(cacheable=true)
    public static ShiftSkillSummary getSkillFlagsForShift(Id shiftId, Id contactId) {
        List<Shift_Required_Skill__c> requiredSkills = [
            SELECT Skill__c, Skill__r.Name
            FROM Shift_Required_Skill__c
            WHERE Volunteer_Shift__c = :shiftId
            WITH USER_MODE
        ];

        if (requiredSkills.isEmpty()) {
            return new ShiftSkillSummary();
        }

        Set<Id> requiredSkillIds = new Set<Id>();
        for (Shift_Required_Skill__c srs : requiredSkills) {
            requiredSkillIds.add(srs.Skill__c);
        }

        Set<Id> heldSkillIds = new Set<Id>();
        for (Volunteer_Skill__c vs : [
            SELECT Skill__c
            FROM Volunteer_Skill__c
            WHERE Contact__c = :contactId AND Skill__c IN :requiredSkillIds
            WITH USER_MODE
        ]) {
            heldSkillIds.add(vs.Skill__c);
        }

        ShiftSkillSummary summary = new ShiftSkillSummary();

        for (Shift_Required_Skill__c srs : requiredSkills) {
            SkillFlag flag = new SkillFlag();
            flag.skillId = srs.Skill__c;
            flag.skillName = srs.Skill__r.Name;
            flag.held = heldSkillIds.contains(srs.Skill__c);
            summary.skills.add(flag);
            if (!flag.held) summary.hasSkillFlags = true;
        }

        return summary;
    }

    @AuraEnabled(cacheable=true)
    public static List<SkillFlag> getSkillFlagsForShiftGuest(Id shiftId) {
        List<SkillFlag> flags = new List<SkillFlag>();
        for (Shift_Required_Skill__c srs : [
            SELECT Skill__c, Skill__r.Name
            FROM Shift_Required_Skill__c
            WHERE Volunteer_Shift__c = :shiftId
            WITH USER_MODE
        ]) {
            SkillFlag flag = new SkillFlag();
            flag.skillId = srs.Skill__c;
            flag.skillName = srs.Skill__r.Name;
            flag.held = false;
            flags.add(flag);
        }
        return flags;
    }
}
