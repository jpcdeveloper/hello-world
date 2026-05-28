import { LightningElement, track, wire } from 'lwc';
import getPublishedShifts from '@salesforce/apex/VolunteerShiftController.getPublishedShifts';

const COLUMNS = [
    { label: 'Shift', fieldName: 'name', type: 'text' },
    { label: 'Date', fieldName: 'formattedDate', type: 'text' },
    { label: 'Location', fieldName: 'location', type: 'text' },
    { label: 'Confirmed', fieldName: 'confirmedCount', type: 'number' },
    { label: 'Capacity', fieldName: 'capacity', type: 'number' },
    { label: 'Status', fieldName: 'status', type: 'text' },
    {
        type: 'action',
        typeAttributes: {
            rowActions: [{ label: 'Find Cover', name: 'find_cover' }]
        }
    }
];

export default class VolunteerCoverageDashboard extends LightningElement {
    @track shifts = [];
    @track isLoading = true;
    columns = COLUMNS;

    connectedCallback() {
        this.loadShifts();
    }

    loadShifts() {
        getPublishedShifts({ locationFilter: null })
            .then(data => {
                this.shifts = data.map(s => ({
                    ...s,
                    formattedDate: s.shiftDate
                        ? new Date(s.shiftDate).toLocaleDateString('en-GB')
                        : ''
                }));
                this.isLoading = false;
            })
            .catch(() => { this.isLoading = false; });
    }

    handleRowAction(event) {
        const action = event.detail.action;
        const row = event.detail.row;
        if (action.name === 'find_cover') {
            this.dispatchEvent(new CustomEvent('findcover', { detail: { shiftId: row.id } }));
        }
    }
}
