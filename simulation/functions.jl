
"""
functions.jl : contains the definition of functions that are NOT needed for initializing our system on the infrastructure
"""

function read_non_hidden_files(repo::AbstractString)::Vector{String}
    filelist = readdir(repo, join=true);
    filter!(!isdir, filelist);
    filelist = basename.(filelist);

    # ignore files starting with . and _
    return filter(x->!startswith(x, r"\.|_"), filelist)
end

"""
 function that calculates the status of the simulation as a string of blocks
 and their occupancies in terms of train id, superblocks included;
 has also a hashing function to try to speed up
"""
function netStatus(RN::Network; hashing::Bool=false)

    BK = RN.blocks;
    ST = RN.stations;

    status = "\n";
    for blk in values(BK) # we might need a sort here because the order of keys may change
        if blk.nt > 0 # save into status if not empty
            status *= "$(blk.nt)::$(blk.id)::$(blk.train)\n\n";
        end
    end
    status *= "###############################\n\n";
    for station in values(ST) # we might need a sort here because the order of keys may change
        nt = sum([length(x) for x in values(station.train)]); # save into status if not empty
        if nt>0
            status *= "$(station.id):: $(station.train)\n\n";
        end
    end
    status *= "###############################\n\n";
    # blocks and stations in a superblock keep their occupancy in the superblock only
    for sblock in values(RN.superblocks)
        if sblock.id > 0 && !sblock.isempty
            status *= "superblock $(sblock.id):: $(sblock.trainid)\n\n";
        end
    end

    #hashing && return sha256(status) |> bytes2hex; #sha256()->hexadecimal; bytes2hex(sha256())->string
    hashing && return hash(status);

    return status
end

"""
Resets the dynamical variables of trains in case of multiple simulation runs
"""
function resetSimulation(FL::Fleet)#,RN::Network
    Opt["print_flow"] && @info "Resetting Fleet dynamical properties before restarting."
    for Train in values(FL.train)
        Train.dyn = DynTrain(0,"","");
    end
end

import Base.sort!
sort!(v::Vector{Transit}) = sort!(v, by=x->x.duetime) # usage: FL.train["SB29541"].schedule

import Base.issorted
issorted(v::Vector{Transit}) = issorted(v, by=x->x.duetime) # usage: FL.train["SB29541"].schedule

function outputRailML(outfilename::String, df_timetable::DataFrame)

    @info "RailML export is taken care in the postprocessing folder now.";
    return;

end