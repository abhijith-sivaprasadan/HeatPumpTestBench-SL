function hp_p1_selftest()
A=zeros(3,16); A(:,1)=(0:2)';
assert(hp_p1_compare(A,A));
B=A; B(2,5)=1; assert(~hp_p1_compare(A,B));
B=A; B(2,1)=1.1; assert(~hp_p1_compare(A,B));
B=A; B(2,2)=1e-4; assert(~hp_p1_compare(A,B));
B=A; B(2,2)=1e-10; assert(hp_p1_compare(A,B));
B=A; B(2,2)=NaN; must_error(A,B,'HP:P1:Nonfinite');
must_error(A,A(1:2,:),'HP:P1:Shape');
end
function must_error(A,B,id)
try
    hp_p1_compare(A,B);
catch e
    assert(strcmp(e.identifier,id)); return
end
error('HP:P1:Selftest','Comparator accepted invalid trace');
end
