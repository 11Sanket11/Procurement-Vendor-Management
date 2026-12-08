trigger PurchaseOrderTrigger on PurchaseOrder__c (before insert, before update, after update) {

    if(Trigger.isBefore)
    {
        PurchaseOrderTriggerHandler.handleBefore(
            Trigger.new,
            Trigger.oldMap
        );
    }

    if(Trigger.isAfter)
    {
        PurchaseOrderTriggerHandler.handleAfter(
            Trigger.new,
            Trigger.oldMap
        );
    }
}
