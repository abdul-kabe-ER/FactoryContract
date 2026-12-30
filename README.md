# 07 — Factory Contract

## What is the topic?

In the factory pattern, one contract **deploys other contracts** and keeps a
list (registry) of them. In real life, the Uniswap factory creates a new
contract for every token pair, and in the same way, factories are also used to
create NFT collections or a separate wallet/vault for every user. The benefit
is that all children are created from one place, their record is kept, and the
frontend knows which contracts are genuine (created by the factory).

## How does the contract work?

Contracts: `src/ContractFactory.sol` and `src/ChildContract.sol`

- **`ChildContract`** — a small SimpleStorage-style contract with its own
  `owner` and its own `value`. Only the owner can call `setValue` /
  `increment` / `transferOwnership`. Every child is completely independent —
  changing the value of one does not affect another.
- **`createChild(initialValue)`** — anyone can call this. Inside, a new
  contract is deployed with `new ChildContract(msg.sender, initialValue)`. The
  important point is that the child's owner is **the creator (msg.sender)**,
  not the factory — the factory passes the creator's address into the
  constructor.
- **The registry** is kept in three ways:
  - The `s_children` array — all children, accessed by index (`getChild(i)`).
  - The `s_isChild` mapping — whether an address is our child or not
    (`isChild(addr)`). A fake contract deployed from outside is caught by this.
  - The `s_childrenByCreator` mapping — each creator's own children
    (`getChildrenByCreator(addr)`), and `s_childCreator` tells who created a
    child.
- The **`ChildCreated(child, creator, index, initialValue)`** event is emitted
  — the frontend/indexer listens to this event to build the list of new
  children, so there is no need to read the array again and again.
- `getChild` reverts with the custom error
  `ContractFactory__IndexOutOfBounds` on an incorrect index.

## Files

- `src/ContractFactory.sol` — factory + registry
- `src/ChildContract.sol` — the child created by the factory
- `test/ContractFactoryTest.t.sol` — Foundry tests
- `script/DeployContractFactory.s.sol` — deploy script
- `foundry.toml` — Foundry config (solc 0.8.24)

## How to run the Forge tests?

```bash
cd 07-factory-contract
export PATH="$HOME/.foundry/bin:$PATH"
forge test          # all tests
forge test -vv      # with more detail
forge build         # compile only
```

Deploy script (simulation; for an actual deployment, `--broadcast` and a key
are required):

```bash
forge script script/DeployContractFactory.s.sol
```

## Viva / testing questions and answers

**Question 1: Why use the factory pattern? Why not deploy manually every
time?**
Answer: With a factory, all children are created from the same code and from
one place, and their registry is available. The frontend knows which contracts
are genuine, and every user does not need the effort or gas knowledge required
to deploy manually — they only need to call one function. Protocols like
Uniswap run on this pattern.

**Question 2: Why is the child's owner the creator and not the factory? And
how does that happen?**
Answer: If the factory were the owner, the user could not change the value of
their own child. That is why `msg.sender` is passed to the constructor in
`createChild`: `new ChildContract(msg.sender, initialValue)`. Inside the child,
`msg.sender` is the factory (which is why `getFactory()` is saved separately),
but the owner is the person who had it created.

**Question 3: Why use both an array and a mapping for the registry?**
Answer: An array makes it easy to count and list all children, but finding one
specific address in it is expensive (the whole array would have to be scanned).
With the `isChild` mapping, it can be determined in a single step (O(1))
whether an address is our child or not. Both have their own purpose, so both
are kept.

**Question 4: How does `new ChildContract(...)` work on-chain?**
Answer: Solidity's `new` keyword uses the CREATE opcode — the factory deploys
the child's bytecode, the constructor runs, and the new address is returned.
The gas is paid by whoever calls the factory. If the address needs to be
predicted in advance, CREATE2 is used (with a salt); here, simple CREATE is
used.

**Question 5: Can anyone create a child? What if only the owner should be
allowed?**
Answer: In this design, anyone can create one (permissionless, like Uniswap).
If only the factory owner should be allowed, an `onlyOwner` modifier can be
added to restrict `createChild` — but then the owner would have to create a
child for every user personally, which is usually not desired.

**Question 6 (bonus): What is the `ChildCreated` event used for when the
registry already exists?**
Answer: The frontend/indexer (for example, The Graph) listens to events to
build an off-chain list — this is fast and cheap. Reading the on-chain array
takes an RPC call every time, and gas (or at least time, even for a view call);
with the event, a new child is known about immediately.
