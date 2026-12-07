# Read a consistent pool state snapshot

StateLibrary exposes the individual getters for slot0, active liquidity and
global fee growth. Compose them into a read-only integration helper and call
that helper at a pinned block. It is not a swap quote or execution guarantee.

```solidity
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {IPoolManager} from "src/interfaces/IPoolManager.sol";
import {PoolId} from "src/types/PoolId.sol";
import {StateLibrary} from "src/libraries/StateLibrary.sol";

contract PoolStateSnapshot {
    using StateLibrary for IPoolManager;

    struct Snapshot {
        uint160 sqrtPriceX96;
        int24 tick;
        uint24 protocolFee;
        uint24 lpFee;
        uint128 liquidity;
        uint256 feeGrowthGlobal0;
        uint256 feeGrowthGlobal1;
    }

    function read(IPoolManager manager, PoolId id) external view returns (Snapshot memory s) {
        (s.sqrtPriceX96, s.tick, s.protocolFee, s.lpFee) = manager.getSlot0(id);
        s.liquidity = manager.getLiquidity(id);
        (s.feeGrowthGlobal0, s.feeGrowthGlobal1) = manager.getFeeGrowthGlobals(id);
    }
}
```

The view is a reference for integration contracts; it need not be added to
PoolManager. The following uses a locally deployed fixture helper or another
explicitly reviewed deployment. Resolve a block hash, then use the hash-based
EIP-1898 eth_call parameter with requireCanonical where supported:

```ts
const block = await publicClient.getBlock({ blockTag: 'latest' })
if (block.hash == null || block.number == null) throw new Error('missing block provenance')
const snapshot = await publicClient.readContract({
  address: snapshotHelper,
  abi: snapshotAbi,
  functionName: 'read',
  args: [managerAddress, poolId],
  blockHash: block.hash,
  requireCanonical: true,
})
const record = { blockHash: block.hash, blockNumber: block.number.toString(), poolId, snapshot }
```

If the client or provider cannot pin by hash, explicitly record the limitation;
a number-pinned call may still encounter a reorganization. Do not label latest
calls made separately as an atomic observation. Use exact decimal strings for
large numeric values when exporting JSON.

## Fixture validation

- Initialize two local pools with distinct IDs and liquidity.
- Capture a block reference and compare read results with independent
  StateLibrary getters on the same state.
- Change liquidity or fee growth in the next local block; compare both
  snapshots by their respective block references, not the latest head.
- Check that the helper performs no swaps or writes. Uninitialized pools may
  have zero-valued state; zero alone is not a guarantee a pool is usable.

Hooks and subsequent state changes can affect execution. Treat the result as
observed state only; do not derive a guaranteed executable quote from it.
