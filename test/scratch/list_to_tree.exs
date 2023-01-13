defmodule Scratch.One do
  use Macs.DataCase

  @list_data [%Macs.Forum.Post{id: 7, parent_post_id: nil, text: "The opening post", post_tree_id: 12},
              %Macs.Forum.Post{id: 8, parent_post_id: nil, text: "Another root post", post_tree_id: 12},
              %Macs.Forum.Post{id: 9, parent_post_id: 7, text: "Reply to post 7", post_tree_id: 12},
              %Macs.Forum.Post{id: 11, parent_post_id: 7, text: "Reply to post 7, later than 9", post_tree_id: 12},
              %Macs.Forum.Post{id: 10, parent_post_id: 9, text: "Reply to post 9", post_tree_id: 12}]

  @trees_data [%{id: 7, parent_post_id: nil, text: "The opening post", post_tree_id: 12,
                 children: [%{id: 9, parent_post_id: 7, text: "Reply to post 7", post_tree_id: 12,
                              children: [%{id: 10, parent_post_id: 9, text: "Reply to post 9", post_tree_id: 12}]},
                            %{id: 11, parent_post_id: 7, text: "Reply to post 7, later than 9", post_tree_id: 12}]},
               %{id: 8, parent_post_id: nil, text: "Another root post", post_tree_id: 12}
               ]

  describe "topics" do
    test "First test" do

      require Logger

      # make input maps with only fields in @trees_data to make == work
      submap_list = Enum.map(@list_data, &Map.take(&1,[:id, :parent_post_id, :text, :post_tree_id]))
      assert Macs.Util.list_to_tree(submap_list) == @trees_data
    end
  end
end
