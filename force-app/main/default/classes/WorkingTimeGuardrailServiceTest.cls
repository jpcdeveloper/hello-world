@IsTest
private class WorkingTimeGuardrailServiceTest {

    private static Contact makeContact(Decimal paidHours, Decimal volunteerHours) {
        return new Contact(
            LastName = 'Test',
            Current_Weekly_Work_Hours__c = paidHours,
            Max_Volunteer_Hours_Per_Week__c = volunteerHours
        );
    }

    @IsTest
    static void under48Hours_notFlagged() {
        Contact c = makeContact(30, 10);
        WorkingTimeGuardrailService.GuardrailResult r =
            WorkingTimeGuardrailService.evaluate(c);
        System.assert(!r.flagged);
        System.assertEquals(40, r.combinedHours);
    }

    @IsTest
    static void exactly48Hours_notFlagged() {
        Contact c = makeContact(40, 8);
        WorkingTimeGuardrailService.GuardrailResult r =
            WorkingTimeGuardrailService.evaluate(c);
        System.assert(!r.flagged);
    }

    @IsTest
    static void over48Hours_flagged() {
        Contact c = makeContact(40, 10);
        WorkingTimeGuardrailService.GuardrailResult r =
            WorkingTimeGuardrailService.evaluate(c);
        System.assert(r.flagged);
        System.assertEquals(50, r.combinedHours);
        System.assert(r.message.contains('48'));
    }

    @IsTest
    static void nullHours_treatedAsZero() {
        Contact c = makeContact(null, null);
        WorkingTimeGuardrailService.GuardrailResult r =
            WorkingTimeGuardrailService.evaluate(c);
        System.assert(!r.flagged);
        System.assertEquals(0, r.combinedHours);
    }

    @IsTest
    static void unemployed_zeroWorkedHours_notFlagged() {
        Contact c = makeContact(0, 20);
        c.Current_Employment_Status__c = 'Unemployed';
        WorkingTimeGuardrailService.GuardrailResult r =
            WorkingTimeGuardrailService.evaluate(c);
        System.assert(!r.flagged);
    }
}
