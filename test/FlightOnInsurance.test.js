const { expect } = require('chai');
const { ethers } = require('hardhat');
describe('FlightOnInsurance', function () {
 let token, insurance, admin, passenger, outsider;
 const U = value => ethers.parseUnits(String(value),6);
 async function buy() {
  const block = await ethers.provider.getBlock('latest');
  const depart = block.timestamp + 120;
  await insurance.connect(passenger).purchasePolicy(ethers.id('AA123|2027-01-20'), depart);
  await ethers.provider.send('evm_increaseTime',[125]); await ethers.provider.send('evm_mine',[]);
  return 1;
 }
 beforeEach(async function(){
  [admin, passenger, outsider] = await ethers.getSigners();
  token = await ethers.deployContract('MockUSDC');
  insurance = await ethers.deployContract('FlightOnInsurance',[await token.getAddress(),admin.address]);
  await token.mint(admin.address,U(1000)); await token.mint(passenger.address,U(100));
  await token.approve(await insurance.getAddress(),U(1000)); await insurance.addCapital(U(1000));
  await token.connect(passenger).approve(await insurance.getAddress(),U(100));
 });
 it('pays a qualifying 180-minute delay exactly once',async function(){
   const id=await buy(); const before=await token.balanceOf(passenger.address);
   await expect(insurance.connect(admin).settle(id,180)).to.emit(insurance,'FlightSettled').withArgs(id,180,true);
   expect(await token.balanceOf(passenger.address)).to.equal(before+U(100));
   await expect(insurance.settle(id,180)).to.be.revertedWithCustomError(insurance,'PolicyInactive');
   expect(await insurance.lockedReserves()).to.equal(0);
 });
 it('expires an ineligible delay without payout',async function(){
   const id=await buy(); const before=await token.balanceOf(passenger.address);
   await insurance.settle(id,179); expect(await token.balanceOf(passenger.address)).to.equal(before);
   expect((await insurance.policies(id)).status).to.equal(2);
 });
 it('rejects unapproved oracle',async function(){
   const id=await buy(); await expect(insurance.connect(outsider).settle(id,200)).to.be.revertedWithCustomError(insurance,'NotOracle');
 });
 it('rejects policy purchases without full collateral',async function(){
   const newInsurance=await ethers.deployContract('FlightOnInsurance',[await token.getAddress(),admin.address]);
   await token.connect(passenger).approve(await newInsurance.getAddress(),U(100));
   const block=await ethers.provider.getBlock('latest');
   await expect(newInsurance.connect(passenger).purchasePolicy(ethers.id('AA|2027-02-01'),block.timestamp+100)).to.be.revertedWithCustomError(newInsurance,'InsufficientAvailableReserves');
 });
 it('prevents non-owner changing oracle',async function(){
  await expect(insurance.connect(outsider).setOracle(outsider.address)).to.be.reverted;
 });
});
