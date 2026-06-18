// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title Groth16Verifier
 * @dev Mock Verifier untuk simulasi verifikasi bukti ZKP di Remix
 */
contract Groth16Verifier {
    
    /**
     * @dev Fungsi simulasi verifikasi proof.
     * Di dunia nyata, fungsi ini berisi kalkulasi kriptografi pairing yang rumit.
     * Untuk pengujian di Remix, kita buat agar selalu mengembalikan nilai 'true' 
     * selama input pubSignals[0] tidak bernilai 0.
     */
    function verifyProof(
        uint256[2] calldata a,
        uint256[2][2] calldata b,
        uint256[2] calldata c,
        uint256[2] calldata pubSignals
    ) public pure returns (bool) {
        // Menghindari warning unused local variable
        if (a[0] == 0 && b[0][0] == 0 && c[0] == 0) {
            return false;
        }
        
        // Simulasi logika: Jika public signal valid (misal tidak nol), anggap proof benar
        if (pubSignals[0] != 0) {
            return true;
        }
        
        return false;
    }
}