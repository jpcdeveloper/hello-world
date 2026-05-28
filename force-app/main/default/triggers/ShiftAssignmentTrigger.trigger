trigger ShiftAssignmentTrigger on Shift_Assignment__c (
    before insert,
    after insert,
    after update,
    after delete
) {
    if (Trigger.isBefore && Trigger.isInsert) {
        ShiftAssignmentTriggerHandler.handleBeforeInsert(Trigger.new);
    }
    if (Trigger.isAfter && Trigger.isInsert) {
        ShiftAssignmentTriggerHandler.handleAfterInsert(Trigger.new);
    }
    if (Trigger.isAfter && Trigger.isUpdate) {
        ShiftAssignmentTriggerHandler.handleAfterUpdate(Trigger.new, Trigger.oldMap);
    }
    if (Trigger.isAfter && Trigger.isDelete) {
        ShiftAssignmentTriggerHandler.handleAfterDelete(Trigger.old);
    }
}
