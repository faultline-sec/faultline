// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// Post a paid task for a worker. The worker marks it finished and is paid once.
contract BzTasks {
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
        Task memory t = tasks[id];
        require(msg.sender == t.worker && !t.done, "not allowed");
        t.done = true;
        (bool ok, ) = payable(t.worker).call{value: t.pay}("");
        require(ok, "pay failed");
    }
}
