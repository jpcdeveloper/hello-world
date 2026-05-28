public without sharing class ApplicationFormController {

    public class ApplicationInput {
        @AuraEnabled public String firstName { get; set; }
        @AuraEnabled public String lastName { get; set; }
        @AuraEnabled public String email { get; set; }
        @AuraEnabled public String phone { get; set; }
        @AuraEnabled public String employmentStatus { get; set; }
        @AuraEnabled public Decimal weeklyWorkHours { get; set; }
        @AuraEnabled public String areasOfInterest { get; set; }
        @AuraEnabled public String availabilityNotes { get; set; }
    }

    @AuraEnabled
    public static Id submitApplication(ApplicationInput input) {
        validateInput(input);

        Volunteer_Application__c app = new Volunteer_Application__c(
            First_Name__c = input.firstName,
            Last_Name__c = input.lastName,
            Email__c = input.email,
            Phone__c = input.phone,
            Employment_Status__c = input.employmentStatus,
            Weekly_Work_Hours__c = input.weeklyWorkHours,
            Areas_of_Interest__c = input.areasOfInterest,
            Availability_Notes__c = input.availabilityNotes,
            Status__c = 'Pending'
        );

        insert app;
        return app.Id;
    }

    private static void validateInput(ApplicationInput input) {
        if (String.isBlank(input.firstName)) {
            throw new AuraHandledException('First name is required.');
        }
        if (String.isBlank(input.lastName)) {
            throw new AuraHandledException('Last name is required.');
        }
        if (String.isBlank(input.email) || !isValidEmail(input.email)) {
            throw new AuraHandledException('A valid email address is required.');
        }
    }

    private static Boolean isValidEmail(String email) {
        String emailRegex = '^[a-zA-Z0-9._%+\\-]+@[a-zA-Z0-9.\\-]+\\.[a-zA-Z]{2,}$';
        Pattern p = Pattern.compile(emailRegex);
        Matcher m = p.matcher(email);
        return m.matches();
    }

    @AuraEnabled
    public static Id approveApplication(Id applicationId) {
        Volunteer_Application__c app = [
            SELECT Id, First_Name__c, Last_Name__c, Email__c, Phone__c,
                   Employment_Status__c, Weekly_Work_Hours__c, Status__c
            FROM Volunteer_Application__c
            WHERE Id = :applicationId
            WITH USER_MODE
            LIMIT 1
        ];

        if (app.Status__c != 'Pending') {
            throw new AuraHandledException('Application is not in Pending status.');
        }

        List<Contact> existing = [
            SELECT Id FROM Contact WHERE Email = :app.Email__c
            WITH USER_MODE LIMIT 1
        ];

        Contact contact;
        if (!existing.isEmpty()) {
            contact = existing[0];
        } else {
            contact = new Contact(
                FirstName = app.First_Name__c,
                LastName = app.Last_Name__c,
                Email = app.Email__c,
                Phone = app.Phone__c,
                Current_Employment_Status__c = app.Employment_Status__c,
                Current_Weekly_Work_Hours__c = app.Weekly_Work_Hours__c,
                Email_Opt_In__c = true
            );
            insert contact;
        }

        app.Status__c = 'Approved';
        app.Contact__c = contact.Id;
        update app;

        return contact.Id;
    }
}
