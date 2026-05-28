import { LightningElement, track } from 'lwc';
import getPublishedShifts from '@salesforce/apex/VolunteerShiftController.getPublishedShifts';
import findCoverCandidates from '@salesforce/apex/CoverSearchService.findCoverCandidates';

const COLUMNS = [
    { label: 'Name', fieldName: 'name', type: 'text' },
    { label: 'Email', fieldName: 'email', type: 'email' },
    { label: 'Phone', fieldName: 'phone', type: 'phone' },
    { label: 'DBS Level', fieldName: 'dbsLevel', type: 'text' },
    {
        label: 'Skills Match',
        fieldName: 'skillsMatch',
        type: 'boolean'
    },
    { label: 'Matched Skills', fieldName: 'matchedSkillsLabel', type: 'text' },
    { label: 'Missing Skills', fieldName: 'missingSkillsLabel', type: 'text' }
];

export default class LastMinuteCoverSearch extends LightningElement {
    @track shiftOptions = [];
    @track selectedShiftId = '';
    @track candidates = [];
    @track isSearching = false;
    @track searched = false;
    columns = COLUMNS;

    connectedCallback() {
        getPublishedShifts({ locationFilter: null })
            .then(shifts => {
                this.shiftOptions = shifts.map(s => ({
                    label: s.name + (s.shiftDate
                        ? ' – ' + new Date(s.shiftDate).toLocaleDateString('en-GB')
                        : ''),
                    value: s.id
                }));
            })
            .catch(() => {});
    }

    handleShiftChange(event) {
        this.selectedShiftId = event.detail.value;
        this.searched = false;
        this.candidates = [];
    }

    handleSearch() {
        if (!this.selectedShiftId) return;
        this.isSearching = true;
        this.searched = false;

        findCoverCandidates({ shiftId: this.selectedShiftId })
            .then(data => {
                this.candidates = data.map(c => ({
                    ...c,
                    matchedSkillsLabel: (c.matchedSkills || []).join(', ') || '—',
                    missingSkillsLabel: (c.missingSkills || []).join(', ') || '—'
                }));
                this.isSearching = false;
                this.searched = true;
            })
            .catch(() => {
                this.isSearching = false;
                this.searched = true;
            });
    }

    get hasCandidates() {
        return this.candidates.length > 0;
    }
}
