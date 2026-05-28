import { LightningElement, track } from 'lwc';
import submitApplication from '@salesforce/apex/ApplicationFormController.submitApplication';

const EMPLOYMENT_OPTIONS = [
    { label: 'Employed', value: 'Employed' },
    { label: 'Self-employed', value: 'Self-employed' },
    { label: 'Unemployed', value: 'Unemployed' },
    { label: 'Retired', value: 'Retired' },
    { label: 'Student', value: 'Student' }
];

export default class ApplicationForm extends LightningElement {
    @track firstName = '';
    @track lastName = '';
    @track email = '';
    @track phone = '';
    @track employmentStatus = '';
    @track weeklyWorkHours = 0;
    @track areasOfInterest = '';
    @track availabilityNotes = '';
    @track isSubmitting = false;
    @track submitted = false;
    @track errorMessage = '';

    employmentOptions = EMPLOYMENT_OPTIONS;

    handleChange(event) {
        const field = event.currentTarget.dataset.field;
        this[field] = event.detail.value;
    }

    handleSubmit() {
        this.errorMessage = '';

        if (!this.firstName || !this.lastName || !this.email) {
            this.errorMessage = 'Please complete all required fields.';
            return;
        }

        this.isSubmitting = true;
        submitApplication({
            input: {
                firstName: this.firstName,
                lastName: this.lastName,
                email: this.email,
                phone: this.phone,
                employmentStatus: this.employmentStatus,
                weeklyWorkHours: this.weeklyWorkHours,
                areasOfInterest: this.areasOfInterest,
                availabilityNotes: this.availabilityNotes
            }
        })
            .then(() => {
                this.submitted = true;
                this.isSubmitting = false;
            })
            .catch(err => {
                this.errorMessage = err.body?.message || 'Unable to submit application. Please try again.';
                this.isSubmitting = false;
            });
    }
}
