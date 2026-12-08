public class PurchaseOrderService {

    public static void handleBeforeInsert(
        List<PurchaseOrder__c> newRecords
    )
    {
        // ---------------------------------------------------------
        // 1. Collect Vendor IDs
        // ---------------------------------------------------------

        Set<Id> vendorIds = new Set<Id>();

        for(PurchaseOrder__c newPO : newRecords)
        {
            if(newPO.Vendor__c != null)
            {
                vendorIds.add(newPO.Vendor__c);
            }
        }


        // ---------------------------------------------------------
        // 2. Query all required Vendors ONCE
        // ---------------------------------------------------------

        Map<Id, Vendor__c> vendorMap =
            new Map<Id, Vendor__c>();

        if(!vendorIds.isEmpty())
        {
            List<Vendor__c> vendors = [
                SELECT Id,
                    Active__c,
                    CurrentOutstanding__c,
                    CreditLimit__c
                FROM Vendor__c
                WHERE Id IN :vendorIds
            ];

            vendorMap.putAll(vendors);
        }


        // ---------------------------------------------------------
        // 3. Process each Purchase Order
        // ---------------------------------------------------------

        for(PurchaseOrder__c newPO : newRecords)
        {
            // Vendor is required when submitting
            if(newPO.Status__c == 'Submitted' &&
            newPO.Vendor__c == null)
            {
                newPO.addError(
                    'A Vendor is required before submitting the Purchase Order.'
                );

                continue;
            }


            // -----------------------------------------------------
            // 4. Submission validations
            // -----------------------------------------------------

            if(newPO.Status__c == 'Submitted')
            {
                Vendor__c vendor =
                    vendorMap.get(newPO.Vendor__c);

                if(vendor != null)
                {
                    // Vendor must be active
                    if(!vendor.Active__c)
                    {
                        newPO.addError(
                            'Cannot submit Purchase Order because the Vendor is inactive.'
                        );
                    }


                    // Check Vendor credit limit
                    Decimal newOutstanding =
                        vendor.CurrentOutstanding__c +
                        newPO.TotalAmount__c;

                    if(newOutstanding > vendor.CreditLimit__c)
                    {
                        newPO.addError(
                            'Purchase Order exceeds the Vendor\'s credit limit.'
                        );
                    }


                    // -------------------------------------------------
                    // 5. Determine approval level
                    // -------------------------------------------------

                    if(newPO.TotalAmount__c < 50000)
                    {
                        newPO.ApprovalLevel__c = 'Manager';
                        newPO.ApprovalStatus__c = 'Pending';
                    }
                    else if(newPO.TotalAmount__c <= 500000)
                    {
                        newPO.ApprovalLevel__c = 'Department Head';
                        newPO.ApprovalStatus__c = 'Pending';
                    }
                    else
                    {
                        newPO.ApprovalLevel__c = 'Finance + Procurement';
                        newPO.ApprovalStatus__c = 'Pending';
                    }
                }
            }
        }
    }



    public static void handleBeforeUpdate(
    List<PurchaseOrder__c> newRecords,
    Map<Id, PurchaseOrder__c> oldMap
    )
    {
        // ---------------------------------------------------------
        // 1. Collect Vendor IDs for POs transitioning
        //    from Draft → Submitted
        // ---------------------------------------------------------

        Set<Id> vendorIds = new Set<Id>();

        for(PurchaseOrder__c newPO : newRecords)
        {
            PurchaseOrder__c oldPO =
                oldMap.get(newPO.Id);

            if(oldPO.Status__c == 'Draft' &&
            newPO.Status__c == 'Submitted')
            {
                if(newPO.Vendor__c != null)
                {
                    vendorIds.add(newPO.Vendor__c);
                }
            }
        }


        // ---------------------------------------------------------
        // 2. Query Vendors ONCE
        // ---------------------------------------------------------

        Map<Id, Vendor__c> vendorMap =
            new Map<Id, Vendor__c>();

        if(!vendorIds.isEmpty())
        {
            List<Vendor__c> vendors = [
                SELECT Id,
                    Active__c,
                    CurrentOutstanding__c,
                    CreditLimit__c
                FROM Vendor__c
                WHERE Id IN :vendorIds
            ];

            vendorMap.putAll(vendors);
        }


        // ---------------------------------------------------------
        // 3. Process each Purchase Order
        // ---------------------------------------------------------

        for(PurchaseOrder__c newPO : newRecords)
        {
            PurchaseOrder__c oldPO =
                oldMap.get(newPO.Id);

            // Only process Draft → Submitted
            if(oldPO.Status__c == 'Draft' &&
            newPO.Status__c == 'Submitted')
            {
                // -------------------------------------------------
                // Vendor is mandatory
                // -------------------------------------------------

                if(newPO.Vendor__c == null)
                {
                    newPO.addError(
                        'A Vendor is required before submitting the Purchase Order.'
                    );

                    continue;
                }


                // -------------------------------------------------
                // Get Vendor from Map
                // -------------------------------------------------

                Vendor__c vendor =
                    vendorMap.get(newPO.Vendor__c);


                if(vendor != null)
                {
                    // ---------------------------------------------
                    // Vendor must be active
                    // ---------------------------------------------

                    if(!vendor.Active__c)
                    {
                        newPO.addError(
                            'Cannot submit Purchase Order because the Vendor is inactive.'
                        );
                    }


                    // ---------------------------------------------
                    // Credit limit validation
                    // ---------------------------------------------

                    Decimal newOutstanding =
                        vendor.CurrentOutstanding__c +
                        newPO.TotalAmount__c;

                    if(newOutstanding > vendor.CreditLimit__c)
                    {
                        newPO.addError(
                            'Purchase Order exceeds the Vendor\'s credit limit.'
                        );
                    }
                }


                // -------------------------------------------------
                // Determine approval level
                // -------------------------------------------------

                if(newPO.TotalAmount__c < 50000)
                {
                    newPO.ApprovalLevel__c = 'Manager';
                    newPO.ApprovalStatus__c = 'Pending';
                }
                else if(newPO.TotalAmount__c <= 500000)
                {
                    newPO.ApprovalLevel__c = 'Department Head';
                    newPO.ApprovalStatus__c = 'Pending';
                }
                else
                {
                    newPO.ApprovalLevel__c = 'Finance + Procurement';
                    newPO.ApprovalStatus__c = 'Pending';
                }
            }
        }
    }


    public static void handleAfterUpdate(
    List<PurchaseOrder__c> newRecords,
    Map<Id, PurchaseOrder__c> oldMap
    )
    {
        // ---------------------------------------------------------
        // 1. Collect Vendor IDs affected by relevant status changes
        // ---------------------------------------------------------

        Set<Id> vendorIds = new Set<Id>();

        for(PurchaseOrder__c newPO : newRecords)
        {
            PurchaseOrder__c oldPO =
                oldMap.get(newPO.Id);

            Boolean approved =
                oldPO.Status__c == 'Submitted' &&
                newPO.Status__c == 'Approved';

            Boolean cancelled =
                oldPO.Status__c == 'Approved' &&
                newPO.Status__c == 'Cancelled';

            if((approved || cancelled) &&
            newPO.Vendor__c != null)
            {
                vendorIds.add(newPO.Vendor__c);
            }
        }


        // ---------------------------------------------------------
        // 2. Nothing to do if no relevant Vendor exists
        // ---------------------------------------------------------

        if(vendorIds.isEmpty())
        {
            return;
        }


        // ---------------------------------------------------------
        // 3. Query affected Vendors ONCE
        // ---------------------------------------------------------

        List<Vendor__c> vendors = [
            SELECT Id,
                CurrentOutstanding__c
            FROM Vendor__c
            WHERE Id IN :vendorIds
        ];

        Map<Id, Vendor__c> vendorMap =
            new Map<Id, Vendor__c>(vendors);


        // ---------------------------------------------------------
        // 4. Store Vendors that need to be updated
        // ---------------------------------------------------------

        Map<Id, Vendor__c> vendorsToUpdate =
            new Map<Id, Vendor__c>();


        // ---------------------------------------------------------
        // 5. Process each Purchase Order
        // ---------------------------------------------------------

        for(PurchaseOrder__c newPO : newRecords)
        {
            PurchaseOrder__c oldPO =
                oldMap.get(newPO.Id);

            Vendor__c vendor =
                vendorMap.get(newPO.Vendor__c);

            if(vendor == null)
            {
                continue;
            }


            // -----------------------------------------------------
            // Submitted → Approved
            // Increase Vendor outstanding
            // -----------------------------------------------------

            if(oldPO.Status__c == 'Submitted' &&
            newPO.Status__c == 'Approved')
            {
                vendor.CurrentOutstanding__c +=
                    newPO.TotalAmount__c;

                vendorsToUpdate.put(
                    vendor.Id,
                    vendor
                );
            }


            // -----------------------------------------------------
            // Approved → Cancelled
            // Decrease Vendor outstanding
            // -----------------------------------------------------

            if(oldPO.Status__c == 'Approved' &&
            newPO.Status__c == 'Cancelled')
            {
                vendor.CurrentOutstanding__c -=
                    newPO.TotalAmount__c;

                vendorsToUpdate.put(
                    vendor.Id,
                    vendor
                );
            }
        }


        // ---------------------------------------------------------
        // 6. Perform ONE bulk DML
        // ---------------------------------------------------------

        if(!vendorsToUpdate.isEmpty())
        {
            update vendorsToUpdate.values();
        }
    }
}