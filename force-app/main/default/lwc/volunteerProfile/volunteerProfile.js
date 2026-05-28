import { LightningElement, track, wire } from 'lwc';
import { getRecord } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import Id from '@salesforce/user/Id';
import getVolunteerProfile from '@salesforce/apex/VolunteerProfileController.getProfile';

const USER_FIELDS = ['User.ContactId'];

export default class VolunteerProfile extends LightningElement {
    @track contactId = null;
    @track isLoading = true;
    @track availabilityRecords = [];
    @track unavailabilityRecords = [];

    @wire(getRecord, { recordId: Id, fields: USER_FIELDS })
    wiredUser({ data, error }) {
        if (data) {
            this.contactId = data.fields.ContactId?.value;
            this.loadProfile();
        } else if (error) {
            this.isLoading = false;
        }
    }

    loadProfile() {
        if (!this.contactId) {
            this.isLoading = false;
            return;
        }
        getVolunteerProfile({ contactId: this.contactId })
            .then(profile => {
                this.availabilityRecords = (profile.availabilities || []).map(a => ({
                    id: a.Id,
                    dayOfWeek: a.Day_of_Week__c,
                    timeRange: this.formatTimeRange(a.Start_Time__c, a.End_Time__c)
                }));
                this.unavailabilityRecords = (profile.unavailabilities || []).map(u => ({
                    id: u.Id,
                    dateRange: this.formatDateRange(u.Start_Date__c, u.End_Date__c),
                    reason: u.Reason__c || ''
                }));
                this.isLoading = false;
            })
            .catch(() => { this.isLoading = false; });
    }

    formatTimeRange(start, end) {
        const fmt = dt => dt
            ? new Date(dt).toLocaleTimeString('en-GB', { hour: '2-digit', minute: '2-digit' })
            : '';
        return start || end ? fmt(start) + ' – ' + fmt(end) : 'All day';
    }

    formatDateRange(start, end) {
        const fmt = d => d
            ? new Date(d).toLocaleDateString('en-GB', { day: 'numeric', month: 'short', year: 'numeric' })
            : '';
        return start === end ? fmt(start) : fmt(start) + ' to ' + fmt(end);
    }

    handleDeleteAvailability(event) {
        const id = event.currentTarget.dataset.availId;
        this.dispatchEvent(new CustomEvent('deleteavailability', { detail: { id } }));
    }

    handleDeleteBlock(event) {
        const id = event.currentTarget.dataset.blockId;
        this.dispatchEvent(new CustomEvent('deleteblock', { detail: { id } }));
    }

    handleAddAvailability() {
        this.dispatchEvent(new CustomEvent('addavailability'));
    }

    handleAddBlock() {
        this.dispatchEvent(new CustomEvent('addblock'));
    }

    showSuccess(message) {
        this.dispatchEvent(new ShowToastEvent({ title: 'Saved', message, variant: 'success' }));
    }
}
