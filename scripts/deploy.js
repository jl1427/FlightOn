const { ethers } = require('hardhat');
async function main() {
  const [deployer] = await ethers.getSigners();
  const token = await ethers.deployContract('MockUSDC'); await token.waitForDeployment();
  const insurance = await ethers.deployContract('FlightOnInsurance', [await token.getAddress(), deployer.address]);
  await insurance.waitForDeployment();
  // Local/testnet demonstration liquidity and balance for the deploying test wallet only.
  await (await token.mint(deployer.address, ethers.parseUnits('10000', 6))).wait();
  await (await token.approve(await insurance.getAddress(), ethers.parseUnits('5000', 6))).wait();
  await (await insurance.addCapital(ethers.parseUnits('5000', 6))).wait();
  console.log(JSON.stringify({ network: (await ethers.provider.getNetwork()).name, token: await token.getAddress(), insurance: await insurance.getAddress(), oracle: deployer.address }, null, 2));
  console.log('Next: Set NEXT_PUBLIC_TOKEN_ADDRESS and NEXT_PUBLIC_INSURANCE_ADDRESS to the addresses above in .env.local');
}
main().catch(e => { console.error(e); process.exitCode = 1; });
