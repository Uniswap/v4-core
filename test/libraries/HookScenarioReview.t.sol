// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {Hooks} from "../../src/libraries/Hooks.sol";
import {MockHooks} from "../../src/test/MockHooks.sol";
import {PoolSwapTest} from "../../src/test/PoolSwapTest.sol";
import {IPoolManager} from "../../src/interfaces/IPoolManager.sol";
import {StateLibrary} from "../../src/libraries/StateLibrary.sol";
import {SwapParams} from "../../src/types/PoolOperation.sol";
import {Deployers} from "test/utils/Deployers.sol";
import {Constants} from "../utils/Constants.sol";

/// @notice Reviewable local fixtures for generated hook scenarios. No RPC,
/// external code execution or production contract changes.
contract HookScenarioReviewTest is Test, Deployers {
    using StateLibrary for IPoolManager;

    MockHooks internal mockHooks;

    enum InvalidResponse {
        None,
        BeforeSwap,
        AfterSwap
    }

    struct Scenario {
        bytes32 payload;
        InvalidResponse invalidResponse;
    }

    function setUp() public {
        MockHooks impl = new MockHooks();
        vm.etch(Constants.ALL_HOOKS, address(impl).code);
        mockHooks = MockHooks(Constants.ALL_HOOKS);
        initializeManagerRoutersAndPoolsWithLiq(mockHooks);
    }

    function runScenario(Scenario memory scenario) internal {
        bytes memory hookData = abi.encode(scenario.payload);
        SwapParams memory params =
            SwapParams({zeroForOne: true, amountSpecified: 100, sqrtPriceLimitX96: SQRT_PRICE_1_2});
        PoolSwapTest.TestSettings memory settings =
            PoolSwapTest.TestSettings({takeClaims: false, settleUsingBurn: false});

        bytes memory beforeData = mockHooks.beforeSwapData();
        bytes memory afterData = mockHooks.afterSwapData();
        (uint160 price, int24 tick, uint24 protocolFee, uint24 lpFee) = manager.getSlot0(key.toId());
        uint128 liquidity = manager.getLiquidity(key.toId());

        if (scenario.invalidResponse == InvalidResponse.None) {
            swapRouter.swap(key, params, settings, hookData);
            assertEq(mockHooks.beforeSwapData(), hookData, "beforeSwap payload");
            assertEq(mockHooks.afterSwapData(), hookData, "afterSwap payload");
            return;
        }

        bytes4 selector = scenario.invalidResponse == InvalidResponse.BeforeSwap
            ? mockHooks.beforeSwap.selector
            : mockHooks.afterSwap.selector;
        mockHooks.setReturnValue(selector, bytes4(0xdeadbeef));
        vm.expectRevert(Hooks.InvalidHookResponse.selector);
        swapRouter.swap(key, params, settings, hookData);

        // A failed callback must not leave partial hook or pool observations.
        assertEq(mockHooks.beforeSwapData(), beforeData, "beforeSwap rollback");
        assertEq(mockHooks.afterSwapData(), afterData, "afterSwap rollback");
        (uint160 nextPrice, int24 nextTick, uint24 nextProtocolFee, uint24 nextLpFee) =
            manager.getSlot0(key.toId());
        assertEq(nextPrice, price, "price rollback");
        assertEq(nextTick, tick, "tick rollback");
        assertEq(nextProtocolFee, protocolFee, "protocol fee rollback");
        assertEq(nextLpFee, lpFee, "LP fee rollback");
        assertEq(manager.getLiquidity(key.toId()), liquidity, "liquidity rollback");
    }

    function testFuzz_successfulScenario(bytes32 payload) public {
        runScenario(Scenario(payload, InvalidResponse.None));
    }

    function testFuzz_invalidBeforeScenario(bytes32 payload) public {
        runScenario(Scenario(payload, InvalidResponse.BeforeSwap));
    }

    function testFuzz_invalidAfterScenario(bytes32 payload) public {
        runScenario(Scenario(payload, InvalidResponse.AfterSwap));
    }
}
