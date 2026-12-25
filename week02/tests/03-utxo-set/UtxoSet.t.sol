// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {MiniTest} from "./MiniTest.sol";
import {UtxoSet} from "../src/UtxoSet.sol";

/// 테스트용 사용자. 이 컨트랙트를 거쳐 부르면 msg.sender 가 사용자 주소가 된다.
contract User {
    function spend(UtxoSet s, uint256[] memory ins, UtxoSet.NewOutput[] memory outs)
        external
        returns (uint256 firstNewId, uint256 fee)
    {
        return s.spend(ins, outs);
    }

    function mint(UtxoSet s, address to, uint256 amount) external returns (uint256) {
        return s.mint(to, amount);
    }
}

contract UtxoSetTest is MiniTest {
    event OutputCreated(uint256 indexed id, address indexed owner, uint256 amount);
    event TxApplied(address indexed spender, uint256 sumIn, uint256 sumOut, uint256 fee);

    UtxoSet internal utxo;
    User internal harin;
    User internal doyun;

    function setUp() public {
        utxo = new UtxoSet(); // 이 테스트 컨트랙트가 발행자다
        harin = new User();
        doyun = new User();
    }

    // ---------- 도우미 ----------

    function _ids(uint256 a) internal pure returns (uint256[] memory r) {
        r = new uint256[](1);
        r[0] = a;
    }

    function _ids(uint256 a, uint256 b) internal pure returns (uint256[] memory r) {
        r = new uint256[](2);
        r[0] = a;
        r[1] = b;
    }

    function _ids(uint256 a, uint256 b, uint256 c) internal pure returns (uint256[] memory r) {
        r = new uint256[](3);
        r[0] = a;
        r[1] = b;
        r[2] = c;
    }

    function _outs(address o1, uint256 a1) internal pure returns (UtxoSet.NewOutput[] memory r) {
        r = new UtxoSet.NewOutput[](1);
        r[0] = UtxoSet.NewOutput(o1, a1);
    }

    function _outs(address o1, uint256 a1, address o2, uint256 a2)
        internal
        pure
        returns (UtxoSet.NewOutput[] memory r)
    {
        r = new UtxoSet.NewOutput[](2);
        r[0] = UtxoSet.NewOutput(o1, a1);
        r[1] = UtxoSet.NewOutput(o2, a2);
    }

    /// 책 장 5 의 하린 지갑: 40,000 (번호 1), 25,000 (번호 2), 10,000 (번호 3)
    function _harinWallet() internal {
        utxo.mint(address(harin), 40_000);
        utxo.mint(address(harin), 25_000);
        utxo.mint(address(harin), 10_000);
    }

    // ---------- mint / getOutput / balanceOf ----------

    function test_Mint_CreatesOutput() public {
        uint256 id = utxo.mint(address(harin), 40_000);
        assertEq(id, 1, unicode"첫 출력의 번호는 1");
        (address owner, uint256 amount, bool spent) = utxo.getOutput(1);
        assertEq(owner, address(harin), unicode"소유자");
        assertEq(amount, 40_000, unicode"금액");
        assertFalse(spent, unicode"새 출력은 쓰지 않은 상태");
        assertTrue(utxo.isUnspent(1), unicode"isUnspent");
        assertEq(utxo.nextId(), 2, unicode"다음 번호");
        assertEq(utxo.totalMinted(), 40_000, unicode"발행 합계");
    }

    function test_Mint_EmitsOutputCreated() public {
        vm.expectEmit(true, true, false, true, address(utxo));
        emit OutputCreated(1, address(harin), 40_000);
        utxo.mint(address(harin), 40_000);
    }

    function test_Mint_OnlyIssuer() public {
        vm.expectRevert(abi.encodeWithSelector(UtxoSet.NotIssuer.selector, address(doyun)));
        doyun.mint(utxo, address(doyun), 1_000);
    }

    function test_Mint_RevertsOnZeroAmount() public {
        vm.expectRevert(UtxoSet.ZeroAmount.selector);
        utxo.mint(address(harin), 0);
    }

    function test_Mint_RevertsOnZeroOwner() public {
        vm.expectRevert(UtxoSet.ZeroOwner.selector);
        utxo.mint(address(0), 1_000);
    }

    function test_GetOutput_RevertsOnUnknown() public {
        vm.expectRevert(abi.encodeWithSelector(UtxoSet.UnknownOutput.selector, 1));
        utxo.getOutput(1);
    }

    function test_Balance_IsSumOfUnspent() public {
        _harinWallet();
        assertEq(utxo.balanceOf(address(harin)), 75_000, unicode"잔액 칸은 없다. 쓰지 않은 출력을 더한 값이 잔액");
        assertEq(utxo.balanceOf(address(doyun)), 0, unicode"출력이 없으면 0");
        assertEq(utxo.totalUnspent(), 75_000, unicode"전체 미사용 합계");
    }

    // ---------- spend: 책 장 5 의 하린 송금 ----------

    function test_Spend_BookExample() public {
        _harinWallet();
        (uint256 firstNewId, uint256 fee) =
            harin.spend(utxo, _ids(1, 2), _outs(address(doyun), 50_000, address(harin), 14_000));
        assertEq(fee, 1_000, unicode"수수료 = 입력 합 65,000 - 출력 합 64,000");
        assertEq(firstNewId, 4, unicode"새 출력은 다음 번호부터 차례로 붙는다");

        assertFalse(utxo.isUnspent(1), unicode"입력 40,000 은 통째로 쓰였다");
        assertFalse(utxo.isUnspent(2), unicode"입력 25,000 은 통째로 쓰였다");
        assertTrue(utxo.isUnspent(3), unicode"입력으로 고르지 않은 10,000 은 그대로");

        (address o4, uint256 a4, bool s4) = utxo.getOutput(4);
        assertEq(o4, address(doyun), unicode"첫 새 출력은 도윤 몫");
        assertEq(a4, 50_000, unicode"도윤 몫 50,000");
        assertFalse(s4, unicode"새 출력은 쓰지 않은 상태");
        (address o5, uint256 a5,) = utxo.getOutput(5);
        assertEq(o5, address(harin), unicode"잔돈은 하린에게 돌아오는 새 출력");
        assertEq(a5, 14_000, unicode"잔돈 14,000");

        assertEq(utxo.balanceOf(address(harin)), 24_000, unicode"하린 잔액 = 10,000 + 14,000");
        assertEq(utxo.balanceOf(address(doyun)), 50_000, unicode"도윤 잔액");
        assertEq(utxo.totalFees(), 1_000, unicode"걷힌 수수료 합계");
    }

    function test_Spend_EmitsTxApplied() public {
        _harinWallet();
        vm.expectEmit(true, false, false, true, address(utxo));
        emit TxApplied(address(harin), 65_000, 64_000, 1_000);
        harin.spend(utxo, _ids(1, 2), _outs(address(doyun), 50_000, address(harin), 14_000));
    }

    function test_Spend_ForgottenChangeBecomesFee() public {
        _harinWallet();
        (, uint256 fee) = harin.spend(utxo, _ids(1, 2), _outs(address(doyun), 50_000));
        assertEq(fee, 15_000, unicode"잔돈 출력을 빠뜨리면 남은 몫이 전부 수수료");
        assertEq(utxo.balanceOf(address(harin)), 10_000, unicode"하린에게는 고르지 않은 10,000 만 남는다");
    }

    function test_Spend_FeeDependsOnlyOnTotals() public {
        _harinWallet();
        (, uint256 fee) = harin.spend(utxo, _ids(1, 2), _outs(address(doyun), 49_000, address(harin), 15_000));
        assertEq(fee, 1_000, unicode"합계가 같으면 출력 배분과 관계없이 수수료가 같다");
    }

    function test_Spend_AllThreeInputsOneChange() public {
        _harinWallet();
        (uint256 firstNewId, uint256 fee) =
            harin.spend(utxo, _ids(1, 2, 3), _outs(address(doyun), 50_000, address(harin), 24_000));
        assertEq(fee, 1_000, unicode"수수료 1,000");
        assertEq(utxo.balanceOf(address(harin)), 24_000, unicode"잔액은 앞의 경우와 같은 24,000");
        assertFalse(utxo.isUnspent(3), unicode"10,000 도 이번에는 쓰였다");
        assertTrue(utxo.isUnspent(firstNewId + 1), unicode"하린에게 남은 출력은 24,000 짜리 하나");
    }

    function test_Spend_ChangeIsSpendableLater() public {
        _harinWallet();
        harin.spend(utxo, _ids(1, 2), _outs(address(doyun), 50_000, address(harin), 14_000));
        (, uint256 fee) = harin.spend(utxo, _ids(5), _outs(address(doyun), 14_000));
        assertEq(fee, 0, unicode"잔돈도 평범한 출력이라 다시 쓸 수 있다");
        doyun.spend(utxo, _ids(4), _outs(address(harin), 50_000));
        assertEq(utxo.balanceOf(address(harin)), 60_000, unicode"10,000 + 도윤이 돌려준 50,000");
        assertEq(utxo.balanceOf(address(doyun)), 14_000, unicode"도윤에게는 14,000 이 남는다");
    }

    // ---------- spend: 거부해야 하는 거래 ----------

    function test_Spend_RejectsDoubleSpendAcrossTx() public {
        _harinWallet();
        harin.spend(utxo, _ids(1), _outs(address(doyun), 39_000));
        vm.expectRevert(abi.encodeWithSelector(UtxoSet.AlreadySpent.selector, 1));
        harin.spend(utxo, _ids(1), _outs(address(doyun), 39_000));
    }

    function test_Spend_RejectsDuplicateInputInSameTx() public {
        _harinWallet();
        // 같은 출력을 한 거래에 두 번 넣어 입력 합을 80,000 으로 부풀리려는 시도
        vm.expectRevert(abi.encodeWithSelector(UtxoSet.AlreadySpent.selector, 1));
        harin.spend(utxo, _ids(1, 1), _outs(address(doyun), 80_000));
    }

    function test_Spend_RejectsNotOwner() public {
        _harinWallet();
        vm.expectRevert(abi.encodeWithSelector(UtxoSet.NotOwner.selector, 1, address(doyun)));
        doyun.spend(utxo, _ids(1), _outs(address(doyun), 40_000));
    }

    function test_Spend_RejectsUnknownInput() public {
        _harinWallet();
        vm.expectRevert(abi.encodeWithSelector(UtxoSet.UnknownOutput.selector, 99));
        harin.spend(utxo, _ids(99), _outs(address(doyun), 1));
    }

    function test_Spend_RejectsIdZero() public {
        _harinWallet();
        vm.expectRevert(abi.encodeWithSelector(UtxoSet.UnknownOutput.selector, 0));
        harin.spend(utxo, _ids(0), _outs(address(doyun), 1));
    }

    function test_Spend_RejectsInsufficientInput() public {
        _harinWallet();
        vm.expectRevert(abi.encodeWithSelector(UtxoSet.InsufficientInput.selector, 40_000, 40_001));
        harin.spend(utxo, _ids(1), _outs(address(doyun), 40_001));
    }

    function test_Spend_ExactAmountZeroFee() public {
        _harinWallet();
        (, uint256 fee) = harin.spend(utxo, _ids(3), _outs(address(doyun), 10_000));
        assertEq(fee, 0, unicode"입력 합과 출력 합이 같으면 수수료 0");
    }

    function test_Spend_RejectsNoInputs() public {
        _harinWallet();
        vm.expectRevert(UtxoSet.NoInputs.selector);
        harin.spend(utxo, new uint256[](0), _outs(address(doyun), 1));
    }

    function test_Spend_RejectsNoOutputs() public {
        _harinWallet();
        vm.expectRevert(UtxoSet.NoOutputs.selector);
        harin.spend(utxo, _ids(1), new UtxoSet.NewOutput[](0));
    }

    function test_Spend_RejectsZeroAmountOutput() public {
        _harinWallet();
        vm.expectRevert(UtxoSet.ZeroAmount.selector);
        harin.spend(utxo, _ids(1), _outs(address(doyun), 39_000, address(harin), 0));
    }

    function test_Spend_RejectsZeroOwnerOutput() public {
        _harinWallet();
        vm.expectRevert(UtxoSet.ZeroOwner.selector);
        harin.spend(utxo, _ids(1), _outs(address(0), 39_000));
    }

    function test_Spend_FailedTxChangesNothing() public {
        _harinWallet();
        utxo.mint(address(doyun), 5_000); // 번호 4, 도윤 소유
        // 입력 1 은 통과하고 입력 4 에서 걸리는 거래. 입력 1 에 해 둔 표시까지 함께 되돌아가야 한다.
        vm.expectRevert(abi.encodeWithSelector(UtxoSet.NotOwner.selector, 4, address(harin)));
        harin.spend(utxo, _ids(1, 4), _outs(address(doyun), 1));
        assertTrue(utxo.isUnspent(1), unicode"실패한 거래의 입력은 그대로 남는다");
        assertEq(utxo.nextId(), 5, unicode"실패한 거래는 출력을 만들지 않는다");
    }

    // ---------- 불변식 ----------

    function test_Invariant_UnspentEqualsMintedMinusFees() public {
        _harinWallet();
        harin.spend(utxo, _ids(1, 2), _outs(address(doyun), 50_000, address(harin), 14_000));
        harin.spend(utxo, _ids(3, 5), _outs(address(doyun), 20_000, address(harin), 3_000));
        doyun.spend(utxo, _ids(4), _outs(address(harin), 49_500));
        assertEq(utxo.totalFees(), 1_000 + 1_000 + 500, unicode"수수료 합계");
        assertEq(utxo.totalUnspent(), utxo.totalMinted() - utxo.totalFees(), unicode"미사용 합계 = 발행 합계 - 수수료 합계");
        assertEq(
            utxo.balanceOf(address(harin)) + utxo.balanceOf(address(doyun)),
            utxo.totalUnspent(),
            unicode"사용자 잔액을 모두 더하면 미사용 합계"
        );
    }

    function testFuzz_PayWithChange(uint64 amount, uint64 pay, uint64 change) public {
        if (amount == 0 || pay == 0 || change == 0) return;
        if (uint256(pay) + change > amount) return;
        uint256 id = utxo.mint(address(harin), amount);
        (, uint256 fee) = harin.spend(utxo, _ids(id), _outs(address(doyun), pay, address(harin), change));
        assertEq(fee, uint256(amount) - pay - change, unicode"수수료 = 입력 - 출력");
        assertFalse(utxo.isUnspent(id), unicode"입력은 통째로 쓰였다");
        assertEq(utxo.balanceOf(address(harin)), change, unicode"하린에게는 잔돈만 남는다");
        assertEq(utxo.balanceOf(address(doyun)), pay, unicode"도윤 몫");
        assertEq(utxo.totalUnspent(), uint256(amount) - fee, unicode"미사용 합계 = 발행 - 수수료");
    }
}
