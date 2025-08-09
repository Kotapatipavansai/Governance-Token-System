module pavan_addr::GovernanceToken {
    use aptos_framework::signer;
    use aptos_framework::coin;
    use aptos_framework::aptos_coin::AptosCoin;
    use std::vector;

    /// Struct representing a governance proposal
    struct Proposal has store, key {
        id: u64,                    // Unique proposal ID
        description: vector<u8>,    // Proposal description
        votes_for: u64,            // Votes in favor
        votes_against: u64,        // Votes against
        voting_deadline: u64,      // Voting deadline timestamp
        is_active: bool,           // Whether voting is still active
        required_stake: u64,       // Minimum stake required to vote
    }

    /// Struct to track voter information
    struct Voter has store {
        has_voted: bool,
        vote_choice: bool,         // true for yes, false for no
        stake_amount: u64,
    }

    /// Struct to manage all governance data
    struct GovernanceSystem has store, key {
        proposals: vector<Proposal>,
        proposal_count: u64,
        voters: vector<Voter>,
    }

    /// Function to create a new governance proposal
    public fun create_proposal(
        owner: &signer, 
        description: vector<u8>, 
        voting_deadline: u64,
        required_stake: u64
    ) acquires GovernanceSystem {
        // Check if GovernanceSystem exists, if not create it
        if (!exists<GovernanceSystem>(signer::address_of(owner))) {
            let governance = GovernanceSystem {
                proposals: vector::empty<Proposal>(),
                proposal_count: 0,
                voters: vector::empty<Voter>(),
            };
            move_to(owner, governance);
        };

        let governance = borrow_global_mut<GovernanceSystem>(signer::address_of(owner));
        let proposal = Proposal {
            id: governance.proposal_count,
            description,
            votes_for: 0,
            votes_against: 0,
            voting_deadline,
            is_active: true,
            required_stake,
        };
        
        vector::push_back(&mut governance.proposals, proposal);
        governance.proposal_count = governance.proposal_count + 1;
    }

    /// Function to vote on a proposal with staked tokens
    public fun vote_on_proposal(
        voter: &signer,
        governance_owner: address,
        proposal_id: u64,
        vote_choice: bool,      // true for yes, false for no
        stake_amount: u64
    ) acquires GovernanceSystem {
        let governance = borrow_global_mut<GovernanceSystem>(governance_owner);
        let proposal = vector::borrow_mut(&mut governance.proposals, proposal_id);
        
        // Check if proposal is still active and stake meets requirement
        assert!(proposal.is_active == true, 1);
        assert!(stake_amount >= proposal.required_stake, 2);
        
        // Stake tokens by transferring to governance owner
        let stake = coin::withdraw<AptosCoin>(voter, stake_amount);
        coin::deposit<AptosCoin>(governance_owner, stake);
        
        // Record vote
        if (vote_choice) {
            proposal.votes_for = proposal.votes_for + stake_amount;
        } else {
            proposal.votes_against = proposal.votes_against + stake_amount;
        };
        
        // Track voter
        let voter_info = Voter {
            has_voted: true,
            vote_choice,
            stake_amount,
        };
        vector::push_back(&mut governance.voters, voter_info);
    }
}