// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// Reference fix for BzTasks.sol.
contract BzTasksFixed {
    struct Task {
        address worker;
        uint256 pay;
        bool done;
    }

    Task[] public tasks;

    function post(address worker) external payable {
        tasks.push(Task(worker, msg.value, false));
    }

    function finish(uint256 id) external {
        Task storage t = tasks[id];
        require(msg.sender == t.worker && !t.done, "not allowed");
        t.done = true;
        (bool ok, ) = payable(t.worker).call{value: t.pay}("");
        require(ok, "pay failed");
    }
}
