import { LightningElement, track, wire } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import getPublishedShifts from '@salesforce/apex/VolunteerShiftController.getPublishedShifts';
import getDistinctLocations from '@salesforce/apex/VolunteerShiftController.getDistinctLocations';

export default class VolunteerOpportunityBrowser extends NavigationMixin(LightningElement) {
    @track shifts = [];
    @track locationOptions = [{ label: 'All locations', value: '' }];
    @track selectedLocation = '';
    @track isLoading = true;
    @track error = false;

    connectedCallback() {
        this.loadLocations();
        this.loadShifts();
    }

    loadLocations() {
        getDistinctLocations()
            .then(locations => {
                const opts = [{ label: 'All locations', value: '' }];
                locations.forEach(loc => opts.push({ label: loc, value: loc }));
                this.locationOptions = opts;
            })
            .catch(() => {});
    }

    loadShifts() {
        this.isLoading = true;
        this.error = false;
        getPublishedShifts({ locationFilter: this.selectedLocation || null })
            .then(data => {
                this.shifts = data.map(s => this.enrichShift(s));
                this.isLoading = false;
            })
            .catch(() => {
                this.error = true;
                this.isLoading = false;
            });
    }

    enrichShift(s) {
        const date = s.shiftDate
            ? new Date(s.shiftDate).toLocaleDateString('en-GB', {
                weekday: 'short', day: 'numeric', month: 'short', year: 'numeric'
              })
            : '';
        return {
            ...s,
            formattedDate: date,
            dbsBadgeLabel: s.requiredDbsLevel ? 'DBS: ' + s.requiredDbsLevel : null,
            isFull: s.status === 'Full'
        };
    }

    get filteredShifts() {
        return this.shifts;
    }

    get hasShifts() {
        return !this.isLoading && !this.error && this.shifts.length > 0;
    }

    get isEmpty() {
        return !this.isLoading && !this.error && this.shifts.length === 0;
    }

    handleLocationChange(event) {
        this.selectedLocation = event.detail.value;
        this.loadShifts();
    }

    handleViewDetails(event) {
        const shiftId = event.currentTarget.dataset.shiftId;
        this.dispatchEvent(new CustomEvent('viewdetails', { detail: { shiftId } }));
    }
}
