module pavan_addr::GovernanceToken {
    use aptos_framework::signer;
    use aptos_framework::coin;
    use aptos_framework::aptos_coin::AptosCoin;
    use std::vector;

    
    struct Proposal has store, key {
        id: u64,                    
        description: vector<u8>,    
        votes_for: u64,            
        votes_against: u64,        
        voting_deadline: u64,      
        is_active: bool,           
        required_stake: u64,       
    }

   
    struct Voter has store {
        has_voted: bool,
        vote_choice: bool,         
        stake_amount: u64,
    }

    
    struct GovernanceSystem has store, key {
        proposals: vector<Proposal>,
        proposal_count: u64,
        voters: vector<Voter>,
    }

    
    public fun create_proposal(
        owner: &signer, 
        description: vector<u8>, 
        voting_deadline: u64,
        required_stake: u64
    ) acquires GovernanceSystem {
        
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

   
    public fun vote_on_proposal(
        voter: &signer,
        governance_owner: address,
        proposal_id: u64,
        vote_choice: bool,      
        stake_amount: u64
    ) acquires GovernanceSystem {
        let governance = borrow_global_mut<GovernanceSystem>(governance_owner);
        let proposal = vector::borrow_mut(&mut governance.proposals, proposal_id);
        
     
        assert!(proposal.is_active == true, 1);
        assert!(stake_amount >= proposal.required_stake, 2);
        
        
        let stake = coin::withdraw<AptosCoin>(voter, stake_amount);
        coin::deposit<AptosCoin>(governance_owner, stake);
        
        
        if (vote_choice) {
            proposal.votes_for = proposal.votes_for + stake_amount;
        } else {
            proposal.votes_against = proposal.votes_against + stake_amount;
        };
        
       
        let voter_info = Voter {
            has_voted: true,
            vote_choice,
            stake_amount,
        };
        vector::push_back(&mut governance.voters, voter_info);
    }

}
