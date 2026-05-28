import { LightningElement, track, wire } from 'lwc';
import { getRecord } from 'lightning/uiRecordApi';
import Id from '@salesforce/user/Id';
import getMyShifts from '@salesforce/apex/VolunteerShiftController.getMyShifts';
import logHours from '@salesforce/apex/VolunteerShiftController.logHours';

const USER_FIELDS = ['User.ContactId'];

export default class HourLogger extends LightningElement {
    @track assignmentOptions = [];
    @track selectedAssignmentId = '';
    @track hours = 0;
    @track isLoading = true;
    @track success = false;
    @track errorMessage = '';

    contactId = null;

    @wire(getRecord, { recordId: Id, fields: USER_FIELDS })
    wiredUser({ data }) {
        if (data) {
            this.contactId = data.fields.ContactId?.value;
            this.loadPastShifts();
        }
    }

    loadPastShifts() {
        const today = new Date();
        today.setHours(0, 0, 0, 0);

        getMyShifts({ contactId: this.contactId })
            .then(shifts => {
                const past = shifts.filter(s => {
                    const d = s.shiftDate ? new Date(s.shiftDate) : null;
                    return d && d < today && s.status === 'Confirmed' && s.assignmentId;
                });
                this.assignmentOptions = past.map(s => ({
                    label: s.name + ' (' + new Date(s.shiftDate).toLocaleDateString('en-GB') + ')',
                    value: s.assignmentId
                }));
                this.isLoading = false;
            })
            .catch(() => { this.isLoading = false; });
    }

    handleAssignmentChange(event) {
        this.selectedAssignmentId = event.detail.value;
    }

    handleHoursChange(event) {
        this.hours = parseFloat(event.detail.value) || 0;
    }

    get isSubmitDisabled() {
        return !this.selectedAssignmentId || this.hours <= 0;
    }

    handleSubmit() {
        this.errorMessage = '';
        logHours({ assignmentId: this.selectedAssignmentId, hours: this.hours })
            .then(() => { this.success = true; })
            .catch(err => {
                this.errorMessage = err.body?.message || 'Unable to log hours. Please try again.';
            });
    }
}
