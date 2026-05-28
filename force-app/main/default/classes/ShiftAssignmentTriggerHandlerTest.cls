@IsTest
private class ShiftAssignmentTriggerHandlerTest {

    @TestSetup
    static void setup() {
        Contact volunteer = new Contact(
            LastName = 'Volunteer',
            Email = 'volunteer@test.com',
            DBS_Level_Held__c = 'Enhanced',
            DBS_Expiry_Date__c = Date.today().addYears(2),
            DBS_Verified__c = true,
            Email_Opt_In__c = true
        );
        insert volunteer;

        Volunteer_Shift__c shift = new Volunteer_Shift__c(
            Name = 'Test Shift',
            Date__c = Date.today().addDays(7),
            Capacity__c = 2,
            Required_DBS_Level__c = 'Enhanced',
            Status__c = 'Open',
            Published_To_Portal__c = true
        );
        insert shift;
    }

    @IsTest
    static void eligibleVolunteer_canSignUp() {
        Contact v = [SELECT Id FROM Contact WHERE LastName = 'Volunteer' LIMIT 1];
        Volunteer_Shift__c s = [SELECT Id FROM Volunteer_Shift__c LIMIT 1];

        Test.startTest();
        Shift_Assignment__c sa = new Shift_Assignment__c(
            Contact__c = v.Id,
            Volunteer_Shift__c = s.Id,
            Status__c = 'Confirmed'
        );
        insert sa;
        Test.stopTest();

        System.assertNotEquals(null, sa.Id, 'Assignment should be created');
    }

    @IsTest
    static void ineligibleDBS_blockedWithMessage() {
        Contact v = new Contact(
            LastName = 'LowDBS',
            Email = 'low@test.com',
            DBS_Level_Held__c = 'Basic',
            DBS_Expiry_Date__c = Date.today().addYears(1),
            DBS_Verified__c = true
        );
        insert v;

        Volunteer_Shift__c s = [SELECT Id FROM Volunteer_Shift__c LIMIT 1];

        Test.startTest();
        try {
            insert new Shift_Assignment__c(
                Contact__c = v.Id,
                Volunteer_Shift__c = s.Id,
                Status__c = 'Confirmed'
            );
            System.assert(false, 'Expected exception');
        } catch (DmlException e) {
            System.assert(e.getMessage().contains('Enhanced'),
                'Error should mention required DBS level');
        }
        Test.stopTest();
    }

    @IsTest
    static void capacityFull_blocksSignUp() {
        Contact v1 = new Contact(LastName = 'Fill1', Email = 'f1@test.com',
            DBS_Level_Held__c = 'Enhanced', DBS_Expiry_Date__c = Date.today().addYears(1),
            DBS_Verified__c = true);
        Contact v2 = new Contact(LastName = 'Fill2', Email = 'f2@test.com',
            DBS_Level_Held__c = 'Enhanced', DBS_Expiry_Date__c = Date.today().addYears(1),
            DBS_Verified__c = true);
        Contact v3 = new Contact(LastName = 'Over', Email = 'over@test.com',
            DBS_Level_Held__c = 'Enhanced', DBS_Expiry_Date__c = Date.today().addYears(1),
            DBS_Verified__c = true);
        insert new List<Contact>{ v1, v2, v3 };

        Volunteer_Shift__c s = [SELECT Id FROM Volunteer_Shift__c LIMIT 1];

        insert new Shift_Assignment__c(Contact__c = v1.Id, Volunteer_Shift__c = s.Id, Status__c = 'Confirmed');
        insert new Shift_Assignment__c(Contact__c = v2.Id, Volunteer_Shift__c = s.Id, Status__c = 'Confirmed');

        Volunteer_Shift__c updated = [SELECT Status__c FROM Volunteer_Shift__c WHERE Id = :s.Id];
        System.assertEquals('Full', updated.Status__c, 'Shift should be Full after 2 assignments');

        Test.startTest();
        try {
            insert new Shift_Assignment__c(Contact__c = v3.Id, Volunteer_Shift__c = s.Id, Status__c = 'Confirmed');
            System.assert(false, 'Expected capacity error');
        } catch (DmlException e) {
            System.assert(e.getMessage().contains('full'));
        }
        Test.stopTest();
    }

    @IsTest
    static void cancellation_reopensShift() {
        Contact v1 = new Contact(LastName = 'CancelMe1', Email = 'c1@test.com',
            DBS_Level_Held__c = 'Enhanced', DBS_Expiry_Date__c = Date.today().addYears(1),
            DBS_Verified__c = true);
        Contact v2 = new Contact(LastName = 'CancelMe2', Email = 'c2@test.com',
            DBS_Level_Held__c = 'Enhanced', DBS_Expiry_Date__c = Date.today().addYears(1),
            DBS_Verified__c = true);
        insert new List<Contact>{ v1, v2 };

        Volunteer_Shift__c s = [SELECT Id FROM Volunteer_Shift__c LIMIT 1];

        Shift_Assignment__c sa1 = new Shift_Assignment__c(
            Contact__c = v1.Id, Volunteer_Shift__c = s.Id, Status__c = 'Confirmed');
        Shift_Assignment__c sa2 = new Shift_Assignment__c(
            Contact__c = v2.Id, Volunteer_Shift__c = s.Id, Status__c = 'Confirmed');
        insert new List<Shift_Assignment__c>{ sa1, sa2 };

        System.assertEquals('Full',
            [SELECT Status__c FROM Volunteer_Shift__c WHERE Id = :s.Id].Status__c);

        Test.startTest();
        sa1.Status__c = 'Cancelled';
        update sa1;
        Test.stopTest();

        System.assertEquals('Open',
            [SELECT Status__c FROM Volunteer_Shift__c WHERE Id = :s.Id].Status__c,
            'Cancellation should reopen the shift');
    }
}
