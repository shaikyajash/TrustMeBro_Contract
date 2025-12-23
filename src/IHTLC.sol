// SPDX-License-Identifier: MIT
pragma solidity 0.8.33;

interface IHTLC {
    struct Order {
        address initiator;
        address redeemer;
        uint256 initiatedAt;
        uint256 timelock;
        uint256 amount;
        uint256 fulfilledAt;
    }

    function token() external view returns (address);

    function orders(
        bytes32
    )
        external
        view
        returns (
            address initiator,
            address redeemer,
            uint256 initiatedAt,
            uint256 timelock,
            uint256 amount,
            uint256 fulfilledAt
        );

    function initialise(address _token) external;
    function initiate(
        address redeemer,
        uint256 timelock,
        uint256 amount,
        bytes32 secretHash
    ) external;
    function redeem(bytes32 orderID, bytes calldata secret) external;
    function refund(bytes32 orderID) external;
    function instantRefund(bytes32 orderID, bytes calldata signature) external;
    function instantRefundDigest(
        bytes32 orderID
    ) external view returns (bytes32);
}
