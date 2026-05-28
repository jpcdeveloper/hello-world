@IsTest
private class SkillMatchServiceTest {

    @TestSetup
    static void setup() {
        Skill__c s1 = new Skill__c(Name = 'First Aid');
        Skill__c s2 = new Skill__c(Name = 'Driving Licence');
        insert new List<Skill__c>{ s1, s2 };

        Contact v = new Contact(LastName = 'Volunteer', Email = 'v@test.com');
        insert v;

        insert new Volunteer_Skill__c(Contact__c = v.Id, Skill__c = s1.Id);

        Volunteer_Shift__c shift = new Volunteer_Shift__c(
            Name = 'Skill Test Shift',
            Status__c = 'Open',
            Published_To_Portal__c = true
        );
        insert shift;

        insert new List<Shift_Required_Skill__c>{
            new Shift_Required_Skill__c(Volunteer_Shift__c = shift.Id, Skill__c = s1.Id),
            new Shift_Required_Skill__c(Volunteer_Shift__c = shift.Id, Skill__c = s2.Id)
        };
    }

    @IsTest
    static void partialMatch_flagsCorrectly() {
        Contact v = [SELECT Id FROM Contact LIMIT 1];
        Volunteer_Shift__c shift = [SELECT Id FROM Volunteer_Shift__c LIMIT 1];

        Test.startTest();
        SkillMatchService.ShiftSkillSummary summary =
            SkillMatchService.getSkillFlagsForShift(shift.Id, v.Id);
        Test.stopTest();

        System.assertEquals(2, summary.skills.size());
        System.assert(summary.hasSkillFlags, 'Volunteer missing Driving Licence');

        Integer heldCount = 0;
        Integer missingCount = 0;
        for (SkillMatchService.SkillFlag flag : summary.skills) {
            if (flag.held) heldCount++;
            else missingCount++;
        }
        System.assertEquals(1, heldCount, 'First Aid held');
        System.assertEquals(1, missingCount, 'Driving Licence missing');
    }

    @IsTest
    static void noRequiredSkills_noFlags() {
        Contact v = [SELECT Id FROM Contact LIMIT 1];
        Volunteer_Shift__c emptyShift = new Volunteer_Shift__c(
            Name = 'No Skills Shift', Status__c = 'Open', Published_To_Portal__c = true);
        insert emptyShift;

        Test.startTest();
        SkillMatchService.ShiftSkillSummary summary =
            SkillMatchService.getSkillFlagsForShift(emptyShift.Id, v.Id);
        Test.stopTest();

        System.assert(!summary.hasSkillFlags);
        System.assert(summary.skills.isEmpty());
    }
}
