public class PurchaseOrderTriggerHandler {

    public static void handleBefore(
        List<PurchaseOrder__c> newRecords,
        Map<Id, PurchaseOrder__c> oldMap
    )
    {
        if(Trigger.isInsert)
        {
            PurchaseOrderService.handleBeforeInsert(newRecords);
        }

        if(Trigger.isUpdate)
        {
            PurchaseOrderService.handleBeforeUpdate(
                newRecords,
                oldMap
            );
        }
    }


    public static void handleAfter(
        List<PurchaseOrder__c> newRecords,
        Map<Id, PurchaseOrder__c> oldMap
    )
    {
        if(Trigger.isUpdate)
        {
            PurchaseOrderService.handleAfterUpdate(
                newRecords,
                oldMap
            );
        }
    }
}