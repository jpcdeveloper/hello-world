@IsTest
private class CoverSearchServiceTest {

    @TestSetup
    static void setup() {
        Skill__c skill = new Skill__c(Name = 'First Aid');
        insert skill;

        Contact v1 = new Contact(
            LastName = 'Available',
            Email = 'avail@test.com',
            DBS_Level_Held__c = 'Enhanced',
            DBS_Expiry_Date__c = Date.today().addYears(1),
            DBS_Verified__c = true
        );
        Contact v2 = new Contact(
            LastName = 'Unavailable',
            Email = 'unavail@test.com',
            DBS_Level_Held__c = 'Enhanced',
            DBS_Expiry_Date__c = Date.today().addYears(1),
            DBS_Verified__c = true
        );
        Contact v3 = new Contact(
            LastName = 'LowDBS',
            Email = 'low@test.com',
            DBS_Level_Held__c = 'Basic',
            DBS_Expiry_Date__c = Date.today().addYears(1),
            DBS_Verified__c = true
        );
        insert new List<Contact>{ v1, v2, v3 };

        Date saturday = getNextSaturday();

        insert new Availability__c(
            Contact__c = v1.Id, Day_of_Week__c = 'Saturday');
        insert new Availability__c(
            Contact__c = v2.Id, Day_of_Week__c = 'Saturday');
        insert new Availability__c(
            Contact__c = v3.Id, Day_of_Week__c = 'Saturday');

        insert new Unavailability__c(
            Contact__c = v2.Id,
            Start_Date__c = saturday,
            End_Date__c = saturday,
            Reason__c = 'Holiday'
        );

        insert new Volunteer_Skill__c(Contact__c = v1.Id, Skill__c = skill.Id);

        Volunteer_Shift__c shift = new Volunteer_Shift__c(
            Name = 'Cover Test Shift',
            Date__c = saturday,
            Required_DBS_Level__c = 'Enhanced',
            Status__c = 'Open',
            Published_To_Portal__c = true
        );
        insert shift;

        insert new Shift_Required_Skill__c(
            Volunteer_Shift__c = shift.Id, Skill__c = skill.Id);
    }

    @IsTest
    static void findsCandidates_excludesUnavailableAndLowDBS() {
        Volunteer_Shift__c shift = [SELECT Id FROM Volunteer_Shift__c LIMIT 1];

        Test.startTest();
        List<CoverSearchService.CoverCandidate> candidates =
            CoverSearchService.findCoverCandidates(shift.Id);
        Test.stopTest();

        System.assertEquals(1, candidates.size(),
            'Only 1 volunteer should match: available + correct DBS');
        System.assertEquals('Available', candidates[0].name.split(' ')[0]);
        System.assert(candidates[0].skillsMatch, 'Volunteer holds First Aid');
    }

    private static Date getNextSaturday() {
        Date d = Date.today();
        while (DateTime.newInstance(d, Time.newInstance(0,0,0,0)).format('EEEE') != 'Saturday') {
            d = d.addDays(1);
        }
        return d;
    }
}
