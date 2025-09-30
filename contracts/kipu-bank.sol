// SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

/// @title KipuBank - Boveda para usuario, con limite global de deposito y umbral máximo por transaccion
/// @author JuanCruzSaladino
/**
 * @notice KipuBank permite a usuarios depositar ETH en bóvedas personales.
 *         - Existe un límite global de depósitos `bankCap` fijado en deploy.
 *         - Existe un umbral immutable `withdrawLimitPerTx` que limita retiros por transacción.
 *         - Se usan errores personalizados, patrón checks-effects-interactions, y un reentrancy guard.
 */
contract KipuBank {
    /*//////////////////////////////////////////////////////////////
                           STATE VARIABLES
    //////////////////////////////////////////////////////////////*/

    /// @notice Per-user vault balances (ETH, in wei).
    mapping(address => uint256) private balances;

    /// @notice Number of deposits made by each user.
    mapping(address => uint256) private userDepositCount;

    /// @notice Number of withdrawals made by each user.
    mapping(address => uint256) private userWithdrawalCount;

    /// @notice Total number of deposits across the bank.
    uint256 public totalDepositsCount;

    /// @notice Total number of withdrawals across the bank.
    uint256 public totalWithdrawalsCount;

    /// @notice Current total ETH held by the bank (sum of all user vaults).
    uint256 private totalBankBalance;

    /// @notice Global deposit cap (in wei) set at construction.
    uint256 public immutable bankCap;

    /// @notice Max allowed withdrawal per transaction (in wei).
    uint256 public immutable withdrawLimitPerTx;

    /// @notice Reentrancy guard state variable (0 = not entered, 1 = entered).
    uint256 private _entered;

    /*//////////////////////////////////////////////////////////////
                                 EVENTS
    //////////////////////////////////////////////////////////////*/

    /// @notice Emitted when a user deposits ETH into their vault.
    event DepositMade(address indexed user, uint256 amount, uint256 userBalance, uint256 totalBankBalance);

    /// @notice Emitted when a user withdraws ETH from their vault.
    event WithdrawalMade(address indexed user, uint256 amount, uint256 userBalance, uint256 totalBankBalance);

    /*//////////////////////////////////////////////////////////////
                                 ERRORS
    //////////////////////////////////////////////////////////////*/

    error KipuBank_ZeroDeposit();
    error KipuBank_BankCapExceeded(uint256 attemptedAmount, uint256 newTotalBalance, uint256 bankCap);
    error KipuBank_InsufficientBalance(uint256 requested, uint256 available);
    error KipuBank_ExceedsWithdrawLimit(uint256 requested, uint256 withdrawLimitPerTx);
    error KipuBank_TransferFailed(address to, uint256 amount);
    error KipuBank_ReentrantCall();

    /*//////////////////////////////////////////////////////////////
                               CONSTRUCTOR
    //////////////////////////////////////////////////////////////*/

    constructor(uint256 _bankCap, uint256 _withdrawLimitPerTx) {
        bankCap = _bankCap;
        withdrawLimitPerTx = _withdrawLimitPerTx;
        _entered = 1; // initialize to not-entered
    }

    /*//////////////////////////////////////////////////////////////
                                MODIFIERS
    //////////////////////////////////////////////////////////////*/

    modifier nonReentrant() {
        if (_entered == 0) revert KipuBank_ReentrantCall();
        _entered = 0;
        _;
        _entered = 1;
    }

    modifier nonZeroDeposit(uint256 amount) {
        if (amount == 0) revert KipuBank_ZeroDeposit();
        _;
    }

    /*//////////////////////////////////////////////////////////////
                          RECEIVE / FALLBACK HANDLERS
    //////////////////////////////////////////////////////////////*/

    receive() external payable {
        if (msg.value == 0) revert KipuBank_ZeroDeposit();
        _deposit(msg.sender, msg.value);
    }

    fallback() external payable {
        if (msg.value > 0) {
            _deposit(msg.sender, msg.value);
        }
    }

    /*//////////////////////////////////////////////////////////////
                                EXTERNAL
    //////////////////////////////////////////////////////////////*/

    function deposit() external payable nonZeroDeposit(msg.value) {
        _deposit(msg.sender, msg.value);
    }

    function withdraw(uint256 amount) external nonReentrant {
        if (amount > withdrawLimitPerTx) revert KipuBank_ExceedsWithdrawLimit(amount, withdrawLimitPerTx);

        uint256 userBalance = balances[msg.sender];
        if (amount > userBalance) revert KipuBank_InsufficientBalance(amount, userBalance);

        unchecked {
            balances[msg.sender] = userBalance - amount;
            totalBankBalance -= amount;
            userWithdrawalCount[msg.sender] += 1;
            totalWithdrawalsCount += 1;
        }

        _safeTransfer(payable(msg.sender), amount);
        emit WithdrawalMade(msg.sender, amount, balances[msg.sender], totalBankBalance);
    }

    function getBalance(address user) external view returns (uint256 balance) {
        return balances[user];
    }

    function getTotalBankBalance() external view returns (uint256 bankBalance) {
        return totalBankBalance;
    }

    function getUserStats(address user) external view returns (uint256 deposits, uint256 withdrawals) {
        return (userDepositCount[user], userWithdrawalCount[user]);
    }

    /*//////////////////////////////////////////////////////////////
                                PRIVATE
    //////////////////////////////////////////////////////////////*/

    function _deposit(address from, uint256 amount) private {
        uint256 newTotal = totalBankBalance + amount;
        if (newTotal > bankCap) revert KipuBank_BankCapExceeded(amount, newTotal, bankCap);

        balances[from] += amount;
        totalBankBalance = newTotal;
        userDepositCount[from] += 1;
        totalDepositsCount += 1;

        emit DepositMade(from, amount, balances[from], totalBankBalance);
    }

    function _safeTransfer(address payable to, uint256 amount) private {
        (bool success, ) = to.call{value: amount}("");
        if (!success) revert KipuBank_TransferFailed(to, amount);
    }
}
