// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {Hooks} from "../../src/libraries/Hooks.sol";
import {IHooks} from "../../src/interfaces/IHooks.sol";

contract HookPermissionInspectionTest is Test {
    using Hooks for IHooks;

    function testFuzz_decodePermissions(address hookAddress) public pure {
        IHooks hook = IHooks(hookAddress);
        Hooks.Permissions memory permissions = hook.getHookPermissions();
        assertEq(permissions.beforeInitialize, uint160(hookAddress) & Hooks.BEFORE_INITIALIZE_FLAG != 0);
        assertEq(permissions.afterInitialize, uint160(hookAddress) & Hooks.AFTER_INITIALIZE_FLAG != 0);
        assertEq(permissions.beforeAddLiquidity, uint160(hookAddress) & Hooks.BEFORE_ADD_LIQUIDITY_FLAG != 0);
        assertEq(permissions.afterAddLiquidity, uint160(hookAddress) & Hooks.AFTER_ADD_LIQUIDITY_FLAG != 0);
        assertEq(permissions.beforeRemoveLiquidity, uint160(hookAddress) & Hooks.BEFORE_REMOVE_LIQUIDITY_FLAG != 0);
        assertEq(permissions.afterRemoveLiquidity, uint160(hookAddress) & Hooks.AFTER_REMOVE_LIQUIDITY_FLAG != 0);
        assertEq(permissions.beforeSwap, uint160(hookAddress) & Hooks.BEFORE_SWAP_FLAG != 0);
        assertEq(permissions.afterSwap, uint160(hookAddress) & Hooks.AFTER_SWAP_FLAG != 0);
        assertEq(permissions.beforeDonate, uint160(hookAddress) & Hooks.BEFORE_DONATE_FLAG != 0);
        assertEq(permissions.afterDonate, uint160(hookAddress) & Hooks.AFTER_DONATE_FLAG != 0);
        assertEq(permissions.beforeSwapReturnDelta, uint160(hookAddress) & Hooks.BEFORE_SWAP_RETURNS_DELTA_FLAG != 0);
        assertEq(permissions.afterSwapReturnDelta, uint160(hookAddress) & Hooks.AFTER_SWAP_RETURNS_DELTA_FLAG != 0);
        assertEq(permissions.afterAddLiquidityReturnDelta, uint160(hookAddress) & Hooks.AFTER_ADD_LIQUIDITY_RETURNS_DELTA_FLAG != 0);
        assertEq(permissions.afterRemoveLiquidityReturnDelta, uint160(hookAddress) & Hooks.AFTER_REMOVE_LIQUIDITY_RETURNS_DELTA_FLAG != 0);
        hook.validateHookPermissions(permissions);
    }

    function test_deltaOnlyFlagIsDecodedButNotValid() public pure {
        IHooks hook = IHooks(address(Hooks.BEFORE_SWAP_RETURNS_DELTA_FLAG));
        Hooks.Permissions memory permissions = hook.getHookPermissions();
        assertTrue(permissions.beforeSwapReturnDelta);
        assertFalse(permissions.beforeSwap);
        assertFalse(hook.isValidHookAddress(3000));
    }
}
