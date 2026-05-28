import { LightningElement, track, wire } from 'lwc';
import getDbsAlerts from '@salesforce/apex/DBSAlertController.getDbsExpiryAlerts';

const COLUMNS = [
    { label: 'Volunteer', fieldName: 'name', type: 'text' },
    { label: 'Email', fieldName: 'email', type: 'email' },
    { label: 'DBS Level', fieldName: 'dbsLevel', type: 'text' },
    { label: 'Expiry Date', fieldName: 'expiryDate', type: 'date',
      typeAttributes: { day: 'numeric', month: 'short', year: 'numeric' } },
    { label: 'Days Until Expiry', fieldName: 'daysUntilExpiry', type: 'number' }
];

export default class DbsExpiryAlerts extends LightningElement {
    @track allRecords = [];
    @track filter = 'expiring';
    @track isLoading = true;
    columns = COLUMNS;

    connectedCallback() {
        getDbsAlerts()
            .then(data => {
                this.allRecords = data;
                this.isLoading = false;
            })
            .catch(() => { this.isLoading = false; });
    }

    get displayRecords() {
        const today = new Date();
        const in30 = new Date();
        in30.setDate(in30.getDate() + 30);

        return this.allRecords.filter(r => {
            const exp = new Date(r.expiryDate);
            if (this.filter === 'expired') return exp < today;
            return exp >= today && exp <= in30;
        });
    }

    get hasAlerts() {
        return this.displayRecords.length > 0;
    }

    get filterLabel() {
        return this.filter === 'expired' ? 'expired' : 'expiring soon';
    }

    get expiringVariant() {
        return this.filter === 'expiring' ? 'brand' : 'neutral';
    }

    get expiredVariant() {
        return this.filter === 'expired' ? 'brand' : 'neutral';
    }

    showExpiring() { this.filter = 'expiring'; }
    showExpired() { this.filter = 'expired'; }
}
