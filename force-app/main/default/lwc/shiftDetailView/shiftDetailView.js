import { LightningElement, api, track, wire } from 'lwc';
import { getRecord } from 'lightning/uiRecordApi';
import Id from '@salesforce/user/Id';
import getShiftDetails from '@salesforce/apex/VolunteerShiftController.getShiftDetails';
import getSkillFlagsForShift from '@salesforce/apex/SkillMatchService.getSkillFlagsForShift';
import signUpForShift from '@salesforce/apex/VolunteerShiftController.signUpForShift';

const CONTACT_ID_FIELD = 'User.ContactId';

export default class ShiftDetailView extends LightningElement {
    @api shiftId;
    @track shift = null;
    @track skillFlags = [];
    @track isLoading = true;
    @track isSigningUp = false;
    @track signUpSuccess = false;
    @track error = null;

    userId = Id;
    contactId = null;

    @wire(getRecord, { recordId: '$userId', fields: [CONTACT_ID_FIELD] })
    wiredUser({ data }) {
        if (data) {
            this.contactId = data.fields.ContactId?.value;
            this.loadDetails();
        }
    }

    connectedCallback() {
        if (!Id) {
            this.loadDetails();
        }
    }

    loadDetails() {
        if (!this.shiftId) return;
        this.isLoading = true;
        getShiftDetails({ shiftId: this.shiftId, contactId: this.contactId || null })
            .then(data => {
                this.shift = this.enrichShift(data);
                this.isLoading = false;
                if (this.contactId) this.loadSkillFlags();
            })
            .catch(err => {
                this.error = err;
                this.isLoading = false;
            });
    }

    loadSkillFlags() {
        getSkillFlagsForShift({ shiftId: this.shiftId, contactId: this.contactId })
            .then(summary => {
                this.skillFlags = (summary.skills || []).map(f => ({
                    ...f,
                    icon: f.held ? 'utility:check' : 'utility:warning',
                    badgeClass: f.held
                        ? 'slds-badge slds-badge_success slds-m-right_x-small'
                        : 'slds-badge slds-m-right_x-small'
                }));
            })
            .catch(() => {});
    }

    enrichShift(s) {
        const dateStr = s.shiftDate
            ? new Date(s.shiftDate).toLocaleDateString('en-GB', {
                weekday: 'long', day: 'numeric', month: 'long', year: 'numeric'
              })
            : 'TBC';

        const formatTime = dt => dt
            ? new Date(dt).toLocaleTimeString('en-GB', { hour: '2-digit', minute: '2-digit' })
            : '';
        const timeStr = s.startTime && s.endTime
            ? formatTime(s.startTime) + ' – ' + formatTime(s.endTime)
            : 'TBC';

        const spacesLeft = s.capacity ? s.capacity - (s.confirmedCount || 0) : null;

        return {
            ...s,
            formattedDate: dateStr,
            formattedTime: timeStr,
            spacesLabel: spacesLeft !== null ? spacesLeft + ' spaces remaining' : 'Unlimited'
        };
    }

    get isAuthenticated() {
        return !!Id;
    }

    get hasSkillFlags() {
        return this.skillFlags.length > 0;
    }

    get hasMissingSkills() {
        return this.skillFlags.some(f => !f.held);
    }

    get canSignUp() {
        if (!this.shift) return false;
        if (this.shift.status === 'Full') return false;
        return this.shift.dbsEligible !== false;
    }

    get signUpBlockedReason() {
        if (!this.shift) return '';
        if (this.shift.status === 'Full') return 'This shift is currently full.';
        if (!this.shift.dbsEligible) return this.shift.dbsMessage;
        return '';
    }

    handleSignUp() {
        this.isSigningUp = true;
        signUpForShift({ shiftId: this.shiftId, contactId: this.contactId })
            .then(() => {
                this.signUpSuccess = true;
                this.isSigningUp = false;
                this.shift = { ...this.shift, alreadySignedUp: true };
            })
            .catch(err => {
                this.isSigningUp = false;
                this.dispatchEvent(new CustomEvent('error', {
                    detail: { message: err.body?.message || 'Sign up failed.' }
                }));
            });
    }

    handleBack() {
        this.dispatchEvent(new CustomEvent('back'));
    }

    handleApply() {
        this.dispatchEvent(new CustomEvent('applyredirect'));
    }
}
