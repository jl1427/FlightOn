// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

/// @notice Educational parametric-insurance prototype. Uses an authorized oracle.
/// @dev The oracle submits a delay in minutes, including a zero delay; it does not access aviation data itself.
contract FlightOnInsurance is Ownable, ReentrancyGuard {
    using SafeERC20 for IERC20;
    IERC20 public immutable paymentToken;
    address public oracle;
    uint256 public constant PREMIUM = 12e6;
    uint256 public constant COVERAGE = 100e6;
    uint256 public constant DELAY_THRESHOLD_MINUTES = 180;
    uint256 public nextPolicyId = 1;
    uint256 public lockedReserves;

    enum Status { Active, Paid, Expired }
    struct Policy {
        address holder;
        bytes32 flightIdHash;
        uint64 departureTime;
        uint64 createdAt;
        Status status;
    }
    mapping(uint256 => Policy) public policies;

    event CapitalAdded(address indexed provider, uint256 amount);
    event PolicyPurchased(uint256 indexed policyId, address indexed holder, bytes32 indexed flightIdHash, uint64 departureTime);
    event FlightSettled(uint256 indexed policyId, uint256 delayMinutes, bool paid);
    event OracleUpdated(address indexed oracle);

    error NotOracle();
    error InsufficientAvailableReserves();
    error InvalidFlight();
    error InvalidPolicy();
    error PolicyInactive();
    error TooEarly();
    error InvalidAddress();

    constructor(address token_, address oracle_) Ownable(msg.sender) {
        if (token_ == address(0) || oracle_ == address(0)) revert InvalidAddress();
        paymentToken = IERC20(token_);
        oracle = oracle_;
    }

    function setOracle(address newOracle) external onlyOwner {
        if (newOracle == address(0)) revert InvalidAddress();
        oracle = newOracle;
        emit OracleUpdated(newOracle);
    }

    function availableReserves() public view returns (uint256) {
        uint256 balance = paymentToken.balanceOf(address(this));
        return balance > lockedReserves ? balance - lockedReserves : 0;
    }

    function addCapital(uint256 amount) external nonReentrant {
        paymentToken.safeTransferFrom(msg.sender, address(this), amount);
        emit CapitalAdded(msg.sender, amount);
    }

    /// @param flightIdHash hash of a normalized flight number + scheduled date, created by the UI.
    function purchasePolicy(bytes32 flightIdHash, uint64 departureTime) external nonReentrant returns (uint256 id) {
        if (flightIdHash == bytes32(0) || departureTime <= block.timestamp) revert InvalidFlight();
        // Reserve against the full worst-case payout, not only the expected loss.
        // The premium is received first, then coverage availability is checked.
        paymentToken.safeTransferFrom(msg.sender, address(this), PREMIUM);
        if (availableReserves() < COVERAGE) revert InsufficientAvailableReserves();
        id = nextPolicyId++;
        policies[id] = Policy(msg.sender, flightIdHash, departureTime, uint64(block.timestamp), Status.Active);
        lockedReserves += COVERAGE;
        emit PolicyPurchased(id, msg.sender, flightIdHash, departureTime);
    }

    /// @notice A trusted oracle MUST verify actual arrival against scheduled arrival off-chain.
    /// @dev Demo permits settlement after scheduled departure. Production should use an arrival + grace timestamp.
    function settle(uint256 policyId, uint256 delayMinutes) external nonReentrant {
        if (msg.sender != oracle) revert NotOracle();
        Policy storage p = policies[policyId];
        if (p.holder == address(0)) revert InvalidPolicy();
        if (p.status != Status.Active) revert PolicyInactive();
        if (block.timestamp < p.departureTime) revert TooEarly();
        lockedReserves -= COVERAGE;
        bool pay = delayMinutes >= DELAY_THRESHOLD_MINUTES;
        p.status = pay ? Status.Paid : Status.Expired;
        if (pay) paymentToken.safeTransfer(p.holder, COVERAGE);
        emit FlightSettled(policyId, delayMinutes, pay);
    }
}
