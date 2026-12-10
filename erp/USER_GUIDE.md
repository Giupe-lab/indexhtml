# ORVEX ERP — User Guide

## Product page and support\n\n- Purchase and product information: https://www.codester.com/items/78839/orvex-erp-enterprise-management-platform?ref=giuseppedattilo?ref=giuseppedattilo\n- Buyer support: use the ORVEX item support section on Codester.\n\n## Overview

ORVEX is a multi-workspace business operations platform. Each company works in its own workspace. Access to records and actions depends on workspace membership and the assigned role.

The first user should create the company workspace and invite additional users only after the installation and authentication settings have been verified.

## Main areas

- **Dashboard:** operational indicators, workspace summaries and recent records.
- **CRM & Sales:** customers, opportunities, quotations, sales orders and fulfilment.
- **Procurement:** suppliers, purchase orders and receiving.
- **Inventory:** products, warehouses, stock balances and stock movements.
- **Projects:** projects and task records.
- **Finance:** operational income and expenses, invoice records, payment tracking and reconciliation.
- **HR:** departments and employee records, subject to HR permissions.
- **Documents:** private workspace file storage.
- **Approvals:** requests, manager decisions and notifications.
- **Administration:** company profile, workspace switching, members, invitations, roles and audit history.

The exact modules and actions visible to a user depend on their role and permissions.

## Suggested first-use sequence

1. Complete the company profile.
2. Review the default warehouse.
3. Add suppliers, products and customers.
4. Create an opportunity for a prospective sale.
5. Prepare a quotation and add its line items.
6. Mark the quotation accepted before converting it into a sales order.
7. Confirm the order and fulfil it from available warehouse stock.
8. Review the resulting inventory movement and draft finance entry.
9. Use Procurement to create purchase orders and record received quantities.
10. Use Finance to review operational invoice records and record payments.
11. Invite team members with the minimum role required for their work.

## Sales workflow

Create a customer, then create an opportunity and quotation. Add one or more quotation lines with quantity, unit price and tax rate. Review the calculated totals.

Only an accepted quotation can be converted into a sales order. Confirm the order before fulfilment. Fulfilment checks stock and posts stock issues through the validated workflow. Review the order and inventory ledger after the operation.

## Procurement and inventory

Create suppliers and products before preparing a purchase order. Submit the order and record goods received against the outstanding quantities. Partial receipts are supported. Stock changes are recorded as ledger movements; users should not attempt to edit stock balances directly.

## Finance

Finance provides operational income/expense records, invoice workflow records and payment tracking. Review each transaction and its source before posting or recording a payment.

**Important:** these records are not a substitute for statutory accounting or Italian electronic invoicing. ORVEX does not currently provide SDI/XML transmission or certify tax compliance.

## Documents and approvals

Upload business documents only after confirming that the workspace and private storage permissions are configured. Use the application's signed download flow. Approval requests should be submitted to the appropriate manager; the decision and notification are recorded in the workspace.

## Members and roles

Invite each person using the email address they will use to sign in. Invitations are email-bound and expire after seven days. Assign the least-privileged role that allows the person to do their job. Review membership when people leave the organization.

## Data safety

- Use strong, unique passwords and enable available account protections.
- Never share user credentials.
- Do not disable Row Level Security to make a screen work.
- Do not put secret/service-role keys in browser code.
- Restrict access to HR, Finance, documents and audit records.
- Back up the database and test restoration.
- Use fictional data while testing a new installation or update.
