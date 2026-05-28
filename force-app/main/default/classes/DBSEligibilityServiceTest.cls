@IsTest
private class DBSEligibilityServiceTest {

    private static Contact makeVolunteer(String level, Date expiry, Boolean verified) {
        return new Contact(
            LastName = 'Test',
            DBS_Level_Held__c = level,
            DBS_Expiry_Date__c = expiry,
            DBS_Verified__c = verified
        );
    }

    private static Volunteer_Shift__c makeShift(String requiredLevel) {
        return new Volunteer_Shift__c(
            Name = 'Test Shift',
            Required_DBS_Level__c = requiredLevel
        );
    }

    @IsTest
    static void shiftRequiresNone_alwaysEligible() {
        Contact v = makeVolunteer('None', null, false);
        Volunteer_Shift__c s = makeShift('None');
        DBSEligibilityService.EligibilityResult r = DBSEligibilityService.checkEligibility(v, s);
        System.assert(r.eligible, 'None required — should always pass');
    }

    @IsTest
    static void notVerified_ineligible() {
        Contact v = makeVolunteer('Enhanced', Date.today().addYears(1), false);
        Volunteer_Shift__c s = makeShift('Enhanced');
        DBSEligibilityService.EligibilityResult r = DBSEligibilityService.checkEligibility(v, s);
        System.assert(!r.eligible);
        System.assert(r.message.contains('verified'));
    }

    @IsTest
    static void expired_ineligible() {
        Contact v = makeVolunteer('Enhanced', Date.today().addDays(-1), true);
        Volunteer_Shift__c s = makeShift('Enhanced');
        DBSEligibilityService.EligibilityResult r = DBSEligibilityService.checkEligibility(v, s);
        System.assert(!r.eligible);
        System.assert(r.message.contains('expired'));
    }

    @IsTest
    static void levelTooLow_ineligible() {
        Contact v = makeVolunteer('Basic', Date.today().addYears(1), true);
        Volunteer_Shift__c s = makeShift('Enhanced');
        DBSEligibilityService.EligibilityResult r = DBSEligibilityService.checkEligibility(v, s);
        System.assert(!r.eligible);
        System.assert(r.message.contains('Enhanced'));
    }

    @IsTest
    static void exactLevel_eligible() {
        Contact v = makeVolunteer('Standard', Date.today().addYears(1), true);
        Volunteer_Shift__c s = makeShift('Standard');
        DBSEligibilityService.EligibilityResult r = DBSEligibilityService.checkEligibility(v, s);
        System.assert(r.eligible);
        System.assertEquals(null, r.message);
    }

    @IsTest
    static void higherLevel_eligible() {
        Contact v = makeVolunteer('Enhanced + Barred List', Date.today().addYears(1), true);
        Volunteer_Shift__c s = makeShift('Enhanced');
        DBSEligibilityService.EligibilityResult r = DBSEligibilityService.checkEligibility(v, s);
        System.assert(r.eligible, 'Higher level should satisfy lower requirement');
    }

    @IsTest
    static void levelOrderMethod_returnsCorrectOrder() {
        System.assertEquals(0, DBSEligibilityService.levelOrder('None'));
        System.assertEquals(1, DBSEligibilityService.levelOrder('Basic'));
        System.assertEquals(2, DBSEligibilityService.levelOrder('Standard'));
        System.assertEquals(3, DBSEligibilityService.levelOrder('Enhanced'));
        System.assertEquals(4, DBSEligibilityService.levelOrder('Enhanced + Barred List'));
    }
}
