require "test_helper"

class Document::SearchDocsTest < ActiveSupport::TestCase
  test "no options returns everything" do
    doc_1 = create :document
    doc_2 = create :document

    assert_equal [doc_1, doc_2], Document::SearchDocs.()
  end

  test "criteria" do
    ruby = create :track, title: "Ruby", slug: "ruby"
    elixir = create :track, title: "Elixir", slug: 'elixir'

    non_track_doc = create :document, track: nil, title: 'Feedback', blurb: 'Give and receive'
    ruby_doc_1 = create :document, track: ruby, title: 'Installation', blurb: 'Step by step'
    ruby_doc_2 = create :document, track: ruby, title: 'Learning', blurb: 'How to learn resources'
    elixir_doc = create :document, track: elixir, title: 'Resources', blurb: 'Links to documents'

    assert_equal [non_track_doc, ruby_doc_1, ruby_doc_2, elixir_doc], Document::SearchDocs.()
    assert_equal [non_track_doc, ruby_doc_1, ruby_doc_2, elixir_doc], Document::SearchDocs.(criteria: " ")
    assert_equal [ruby_doc_1], Document::SearchDocs.(criteria: "install")
    assert_equal [ruby_doc_1], Document::SearchDocs.(criteria: "inst step")
    assert_equal [ruby_doc_2, elixir_doc], Document::SearchDocs.(criteria: "resources")
  end

  test "track_slug" do
    ruby = create :track, title: "Ruby", slug: "ruby"
    elixir = create :track, title: "Elixir", slug: 'elixir'
    common_lisp = create :track, title: "Common Lisp", slug: 'common-lisp'

    # Sanity check: non track doc should not be included
    non_track_doc = create :document, track: nil

    ruby_doc_1 = create :document, track: ruby
    ruby_doc_2 = create :document, track: ruby
    elixir_doc = create :document, track: elixir
    common_lisp_doc = create :document, track: common_lisp

    assert_equal [non_track_doc, ruby_doc_1, ruby_doc_2, elixir_doc, common_lisp_doc], Document::SearchDocs.()
    assert_equal [ruby_doc_1, ruby_doc_2, elixir_doc], Document::SearchDocs.(track_slug: %i[ruby elixir])
    assert_equal [ruby_doc_1, ruby_doc_2], Document::SearchDocs.(track_slug: "ruby")
    assert_equal [common_lisp_doc], Document::SearchDocs.(track_slug: "common-lisp")
  end

  test "pagination" do
    doc_1 = create :document
    doc_2 = create :document
    doc_3 = create :document

    assert_equal [doc_1], Document::SearchDocs.(page: 1, per: 1)
    assert_equal [doc_2], Document::SearchDocs.(page: 2, per: 1)
    assert_equal [doc_3], Document::SearchDocs.(page: 3, per: 1)
    assert_equal [doc_1, doc_2], Document::SearchDocs.(page: 1, per: 2)
    assert_empty Document::SearchDocs.(page: 3, per: 2)
  end

  test "pagination with invalid values" do
    doc_1 = create :document
    doc_2 = create :document
    doc_3 = create :document

    assert_equal [doc_1, doc_2, doc_3], Document::SearchDocs.(page: 0, per: 0)
    assert_equal [doc_1, doc_2, doc_3], Document::SearchDocs.(page: 'foo', per: 'bar')
  end
end
