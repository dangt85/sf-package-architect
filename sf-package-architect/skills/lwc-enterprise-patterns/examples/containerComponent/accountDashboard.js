/**
 * Container Component: Account Dashboard
 *
 * Responsibilities:
 * - Fetch account data from Salesforce
 * - Manage component state (loading, errors, filters)
 * - Handle business logic and data transformations
 * - Coordinate child component interactions
 * - Pass data to presentational components
 *
 * This is a container component following the Container/Presentational pattern.
 * It should contain minimal UI and delegate rendering to presentational components.
 */
import { LightningElement, api, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { refreshApex } from '@salesforce/apex';
import getAccountDetails from '@salesforce/apex/AccountController.getAccountDetails';
import getRelatedOpportunities from '@salesforce/apex/AccountController.getRelatedOpportunities';
import updateAccountStatus from '@salesforce/apex/AccountController.updateAccountStatus';

export default class AccountDashboard extends LightningElement {
  /**
   * Account record ID
   * @type {string}
   */
  @api recordId;

  // State properties
  account;
  opportunities = [];
  isLoading = true;
  error;
  selectedFilter = 'all';

  // Wire service cache references for refresh
  wiredAccountResult;
  wiredOpportunitiesResult;

  /**
   * Wire adapter to fetch account details
   * Uses wire service for automatic caching and reactivity
   */
  @wire(getAccountDetails, { accountId: '$recordId' })
  wiredAccount(result) {
    this.wiredAccountResult = result;
    const { data, error } = result;

    if (data) {
      this.account = this.transformAccountData(data);
      this.error = undefined;
      this.checkLoadingComplete();
    } else if (error) {
      this.handleError('Error loading account details', error);
      this.checkLoadingComplete();
    }
  }

  /**
   * Wire adapter to fetch related opportunities
   */
  @wire(getRelatedOpportunities, { accountId: '$recordId' })
  wiredOpportunities(result) {
    this.wiredOpportunitiesResult = result;
    const { data, error } = result;

    if (data) {
      this.opportunities = this.transformOpportunityData(data);
      this.error = undefined;
      this.checkLoadingComplete();
    } else if (error) {
      this.handleError('Error loading opportunities', error);
      this.checkLoadingComplete();
    }
  }

  /**
   * Transform account data for presentation
   * Business logic: calculate derived fields, format data
   */
  transformAccountData(data) {
    return {
      ...data,
      displayRevenue: this.formatCurrency(data.AnnualRevenue),
      statusClass: this.getStatusClass(data.Status__c),
      hasContacts: data.NumberOfEmployees > 0
    };
  }

  /**
   * Transform opportunity data for presentation
   */
  transformOpportunityData(data) {
    return data.map(opp => ({
      ...opp,
      displayAmount: this.formatCurrency(opp.Amount),
      isWon: opp.StageName === 'Closed Won',
      daysToClose: this.calculateDaysToClose(opp.CloseDate)
    }));
  }

  /**
   * Check if all data loading is complete
   */
  checkLoadingComplete() {
    if (this.wiredAccountResult && this.wiredOpportunitiesResult) {
      this.isLoading = false;
    }
  }

  /**
   * Computed property: filtered opportunities based on selected filter
   * This is business logic that belongs in container component
   */
  get filteredOpportunities() {
    if (this.selectedFilter === 'all') {
      return this.opportunities;
    }

    return this.opportunities.filter(opp => {
      switch (this.selectedFilter) {
        case 'open':
          return !opp.IsClosed;
        case 'won':
          return opp.StageName === 'Closed Won';
        case 'lost':
          return opp.StageName === 'Closed Lost';
        default:
          return true;
      }
    });
  }

  /**
   * Computed property: account summary statistics
   */
  get accountSummary() {
    return {
      totalOpportunities: this.opportunities.length,
      openOpportunities: this.opportunities.filter(o => !o.IsClosed).length,
      totalValue: this.opportunities.reduce((sum, o) => sum + (o.Amount || 0), 0),
      winRate: this.calculateWinRate()
    };
  }

  /**
   * Handle filter change from child component
   * @param {CustomEvent} event - Event dispatched from filter component
   */
  handleFilterChange(event) {
    this.selectedFilter = event.detail.value;

    // Dispatch analytics event for filter usage
    this.dispatchEvent(new CustomEvent('filterchanged', {
      detail: {
        filter: this.selectedFilter,
        resultCount: this.filteredOpportunities.length
      },
      bubbles: true,
      composed: true
    }));
  }

  /**
   * Handle account status update from child component
   * Imperative Apex call for user-initiated action
   */
  async handleStatusUpdate(event) {
    const newStatus = event.detail.status;

    try {
      await updateAccountStatus({
        accountId: this.recordId,
        status: newStatus
      });

      // Refresh wire adapters to show updated data
      await Promise.all([
        refreshApex(this.wiredAccountResult),
        refreshApex(this.wiredOpportunitiesResult)
      ]);

      this.showToast('Success', 'Account status updated', 'success');

      // Dispatch event for parent components
      this.dispatchEvent(new CustomEvent('statusupdated', {
        detail: { accountId: this.recordId, status: newStatus },
        bubbles: true,
        composed: true
      }));

    } catch (error) {
      this.handleError('Error updating account status', error);
    }
  }

  /**
   * Handle opportunity selection from child component
   */
  handleOpportunitySelected(event) {
    const opportunityId = event.detail.opportunityId;

    // Navigate to opportunity record (business logic)
    this.navigateToRecord(opportunityId);

    // Dispatch analytics event
    this.dispatchEvent(new CustomEvent('opportunityviewed', {
      detail: { opportunityId },
      bubbles: true,
      composed: true
    }));
  }

  /**
   * Refresh all dashboard data
   * Public API method callable from parent components
   */
  @api
  async refresh() {
    this.isLoading = true;

    try {
      await Promise.all([
        refreshApex(this.wiredAccountResult),
        refreshApex(this.wiredOpportunitiesResult)
      ]);
    } catch (error) {
      this.handleError('Error refreshing dashboard', error);
    } finally {
      this.isLoading = false;
    }
  }

  // Business logic helper methods

  formatCurrency(value) {
    return value
      ? new Intl.NumberFormat('en-US', {
          style: 'currency',
          currency: 'USD'
        }).format(value)
      : '$0';
  }

  getStatusClass(status) {
    const statusMap = {
      'Active': 'slds-badge_success',
      'Inactive': 'slds-badge_error',
      'Pending': 'slds-badge_warning'
    };
    return statusMap[status] || 'slds-badge';
  }

  calculateDaysToClose(closeDate) {
    if (!closeDate) return null;

    const today = new Date();
    const close = new Date(closeDate);
    const diffTime = close - today;
    const diffDays = Math.ceil(diffTime / (1000 * 60 * 60 * 24));

    return diffDays;
  }

  calculateWinRate() {
    const closedOpps = this.opportunities.filter(o => o.IsClosed);
    if (closedOpps.length === 0) return 0;

    const wonOpps = closedOpps.filter(o => o.StageName === 'Closed Won');
    return Math.round((wonOpps.length / closedOpps.length) * 100);
  }

  navigateToRecord(recordId) {
    // Implementation depends on context (Lightning page vs standalone)
    // This is placeholder for navigation logic
    console.log('Navigate to record:', recordId);
  }

  // Error handling

  handleError(title, error) {
    this.error = error;
    this.showToast(title, this.getErrorMessage(error), 'error');

    // Log error for monitoring
    console.error(title, error);

    // Dispatch error event for parent components
    this.dispatchEvent(new CustomEvent('dashboarderror', {
      detail: { title, error },
      bubbles: true,
      composed: true
    }));
  }

  getErrorMessage(error) {
    if (Array.isArray(error.body)) {
      return error.body.map(e => e.message).join(', ');
    } else if (error.body?.message) {
      return error.body.message;
    } else if (typeof error.message === 'string') {
      return error.message;
    }
    return 'An unexpected error occurred. Please try again.';
  }

  showToast(title, message, variant) {
    this.dispatchEvent(new ShowToastEvent({
      title,
      message,
      variant,
      mode: variant === 'error' ? 'sticky' : 'dismissable'
    }));
  }
}
