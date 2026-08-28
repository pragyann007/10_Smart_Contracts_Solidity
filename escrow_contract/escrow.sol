// SPDX-License-Identifier: GPL-3.0

pragma solidity >=0.8.2 <0.9.0;


contract Escrow{

    uint nextDealId =1 ;


    struct Deal{
        uint dealId;
        string taskassigner_name;
        address taskassigner_address;
        address taskdoer_address;
        string work ;
        uint dealMoney;
        bool isDoerAgree;
        bool isDealCompleted;
        bool isRefunded;
        bool exists;
     }

     mapping (uint dealId=> Deal) public  assignerDeal;


event dealCreated (address creator , uint money , address doer);
event refundGranted (uint dealId , address creator , bool success);
event workCompleted (uint dealId,bool paymentRealesed);
    modifier onlyAssigner (uint dealId){

        require(msg.sender == assignerDeal[dealId].taskassigner_address);
        _;

    }
    modifier workDoneandRefundCheck(uint dealId) {
        require(!assignerDeal[dealId].isDealCompleted &&!assignerDeal[dealId].isRefunded );
        _;
    }
 
    
    

    modifier doerAgree(uint dealId) {

        require(assignerDeal[dealId].isDoerAgree,"This cant be proceded ");
        _;
    }

    modifier checkNonExistentDealId (uint dealId){
        require(dealId<=nextDealId,"Invalid dealId");
        require(assignerDeal[dealId].exists,"Deal id dont existss");
        _;
    }

 

     function createDeal(
        string memory _assignerName ,
        address  _doerAddress,
        string memory _work 
     ) payable  public returns (bool){

        require(msg.value>0,"Funds less than 0 cant be proceded.");
        require(msg.sender != _doerAddress,"Assigner cant be doer.");

     

        assignerDeal[nextDealId] = Deal(
             nextDealId,
            _assignerName,
            msg.sender,
            _doerAddress,
            _work,
            msg.value,
            false,
            false,
            false,
            true

        );
        nextDealId++;
        emit dealCreated(msg.sender, msg.value, _doerAddress);

        return  true ; 
     }


     function acceptDeal(uint dealId ) public checkNonExistentDealId(dealId)   {
        require(msg.sender==assignerDeal[dealId].taskdoer_address,"You arent that doer the task is assign to");

        assignerDeal[dealId].isDoerAgree=true;


     }

     function workDone(uint dealId) public checkNonExistentDealId(dealId) doerAgree(dealId) workDoneandRefundCheck(dealId) {

        require(msg.sender==assignerDeal[dealId].taskassigner_address,"You are not eligble to verify work");
   
    
     

        (bool success,)=payable(assignerDeal[dealId].taskdoer_address).call{value: assignerDeal[dealId].dealMoney  }("");

        require(success,"The transfer is failed");
        assignerDeal[dealId].isDealCompleted = true;


        emit workCompleted(dealId, success);

     }

     function refund(uint dealId) public onlyAssigner(dealId) checkNonExistentDealId(dealId)  workDoneandRefundCheck(dealId)  {


    (bool success,)=payable(assignerDeal[dealId].taskassigner_address).call{value:assignerDeal[dealId].dealMoney }("");

    require(success,"Refund failed");
    emit refundGranted(dealId, assignerDeal[dealId].taskassigner_address, success);
    assignerDeal[dealId].isRefunded= true;
     }

    

}