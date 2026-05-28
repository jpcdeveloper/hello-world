import { LightningElement, track, wire } from 'lwc';
import { getRecord } from 'lightning/uiRecordApi';
import Id from '@salesforce/user/Id';
import getMyShifts from '@salesforce/apex/VolunteerShiftController.getMyShifts';

const USER_FIELDS = ['User.ContactId'];

const COLUMNS = [
    { label: 'Shift', fieldName: 'name' },
    { label: 'Date', fieldName: 'formattedDate' },
    { label: 'Location', fieldName: 'location' },
    { label: 'Status', fieldName: 'status' }
];

const PAST_COLUMNS = [
    { label: 'Shift', fieldName: 'name' },
    { label: 'Date', fieldName: 'formattedDate' },
    { label: 'Location', fieldName: 'location' },
    { label: 'Hours', fieldName: 'hours', type: 'number' }
];

export default class MyShiftsDashboard extends LightningElement {
    @track allShifts = [];
    @track isLoading = true;
    columns = COLUMNS;
    pastColumns = PAST_COLUMNS;

    @wire(getRecord, { recordId: Id, fields: USER_FIELDS })
    wiredUser({ data }) {
        if (data) {
            const contactId = data.fields.ContactId?.value;
            if (contactId) this.loadShifts(contactId);
            else this.isLoading = false;
        }
    }

    loadShifts(contactId) {
        getMyShifts({ contactId })
            .then(data => {
                const today = new Date();
                today.setHours(0, 0, 0, 0);
                this.allShifts = data.map(s => {
                    const d = s.shiftDate ? new Date(s.shiftDate) : null;
                    return {
                        ...s,
                        formattedDate: d ? d.toLocaleDateString('en-GB') : '',
                        isPast: d ? d < today : false
                    };
                });
                this.isLoading = false;
            })
            .catch(() => { this.isLoading = false; });
    }

    get upcomingShifts() {
        return this.allShifts.filter(s => !s.isPast);
    }

    get pastShifts() {
        return this.allShifts.filter(s => s.isPast);
    }

    get hasUpcoming() {
        return this.upcomingShifts.length > 0;
    }

    get hasPast() {
        return this.pastShifts.length > 0;
    }

    get hasAny() {
        return this.allShifts.length > 0;
    }

    get upcomingCount() {
        return this.upcomingShifts.length;
    }

    get totalHours() {
        return this.pastShifts.reduce((sum, s) => sum + (s.hours || 0), 0);
    }

    handleFindShifts() {
        this.dispatchEvent(new CustomEvent('findshifts'));
    }
}
